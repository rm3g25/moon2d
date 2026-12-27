{
  Game.Moon - TMoonGame, the game the program runs.

  One process, one window, states instead of the 2008 launcher+game pair.
  The game boots into the menu (moon over a starfield, Menu), levels
  load from there; Escape returns to the menu, Alt/Ctrl+Enter toggles
  fullscreen anywhere. In game: WASD/arrows move, Space/W jumps, S/Down
  drops through a pad, the arm tracks the mouse. PgUp/PgDn browse screens
  for debugging.

  Logic runs in game units (SetMaxC of 2008, see Game.Space); the SDL
  logical size is the frame, so mouse events arrive already in game units.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Game.Moon;
{$I ..\Moon2D.inc}

interface

uses
  System.Generics.Collections, Sdl2.Core, Sprites.Sets, Game.Config, Game.Loop,
  Monsters.Defs, Render.Sprites, Levels.Defs, Levels.Events, Levels.Dynamics,
  Levels.FarPlane, Levels.Zones,
  Render.Tiles, Render.Objects, Effects.Footing, Effects.Debris, Render.Dynamics,
  Render.Shake, Hero,
  Bullets, Monsters, Monsters.Pilot, Pads.Shelf, Pads.World, Pads.Drift, Pads.Arena,
  Render.Font, Render.Target, Render.Bend, Render.Flare,
  Hud.Briefing, Hud.Messages, Render.Brush, Hud.Vitals, Game.Bonus, Localization,
  Game.Henshin, Game.Shroud, Game.Uptake, Game.Sphere, Game.Trial, Game.Press,
  Game.Arrivals, Game.Cannons, Game.Ram, Game.Wrecks, Game.Capsules,
  Game.Shells,
  Game.StoneTank, Game.Heartbeat, Game.Belt, Game.FarPlane, Render.FarPlane, Game.Fangs,
  Game.Explosions, Game.Blasts,
  Game.Impacts, Game.Eclipse, Game.Throw, Game.Hoist, Game.OrbLauncher,
  Game.HullLives, Game.BossBar, Game.Road, Game.Barge, Game.Flock, Game.Magnet, Game.Pieces,
  Game.BargeFire, Game.Charge, Game.Dive, Game.Ladder, Game.Breakup,
  Game.Wreckage, Game.Landing, Game.Gate, Game.Titles, Game.Upheaval,
  DiscDeath.Scene, DiscDeath.Painter, DiscDeath.Art, DiscRage.Scene,
  DiscRage.Painter,
  Game.HeroOrbs, Orbs.Harvest, Orbs.Patterns, Orbs.Rite, Orbs.Burst,
  Orbs.Grip, Orbs.Shots,
  Events.Director, Scenes.Director, Hud.Charge,
  Hud.Marks, Hud.GoRight, Hud.Energy, Hud.HullBar, Hud.Titles, Audio, Menu;

const
  // Levels are discovered by this pattern at startup; their zones make the
  // campaign, opened one by one as the hero reaches them
  LevelFilePattern = 'level%d.json';
  // A level outside the campaign, started from the main screen once the
  // game has been played to its end
  BonusLevelFile = 'bonuslevel.json';

type
  // gsMenu: the moon-over-starfield menu (Menu) - the boot state.
  // gsIntro: the level's story text waits for a key.
  // gsFinale: the titles' flight and the stars after it - the world goes
  // on till the sky comes, the keys and the mouse are cut, no HUD.
  // gsEnding: the last screen over the menu's sky - mouse only.
  TGameState = (gsMenu, gsIntro, gsPlaying, gsFinale, gsEnding);

  TArmorPings = record
    WaitTicks: Integer; // until the next one may sound
    Last: Integer; // index into ArmorHitSounds
    Dice: TXorShift;
  end;

  // A pad the orbs of the throw take: its number among the wrecks once
  // they grip it, -1 before; its place on the arc round the Ram; let go,
  // whether it has struck
  TThrownPad = record
    Pad: TPad;
    Wreck: Integer;
    Place: TSdlFPoint;
    Struck: Boolean;
  end;

  // A small barge of the air fight and its medkit: none, one to stand on
  // its deck once it is wholly on the screen, one standing there
  TFlockMedkit = (fmNone, fmDue, fmAboard);

{$IFDEF DEBUGKEYS}
  // The stops of the End key on level 2, in their order
  TDebugStop = (dsTrialEnd, dsRam, dsPastBunker, dsAboard, dsAirDoor,
    dsHullEnd);
{$ENDIF}

  TMoonGame = class(TGameApp)
  private
    FMonsters: TMonsterRegistry;
    FLevel: TLevel;
    FTileCache: TSpriteCache;
    FBackgroundCache: TSpriteCache;
    FObjectCache: TSpriteCache;
    // The sets the current level declared, owned here; the level
    // caches resolve through them and are freed before them.
    FLevelSets: TObjectList<TSpriteSet>;
    // Interface art - sky, moon, logo, flags, stars, font atlas - and
    // the weapon set the menu borrows its cursor from. Both outlive
    // every level, both owned here.
    FUiSet: TSpriteSet;
    FWeaponSet: TSpriteSet;
    // The levels' sky art, for the Earth of the menu the titles end on
    FSkySet: TSpriteSet;
    FSprites: TSpriteRenderer;
    FTiles: TTileScreenRenderer;
    FObjects: TObjectScreenRenderer;
    // The far plane of a chase: how far its layers have ridden, and the
    // painter that draws them in place of the screen's backdrop
    FFarPlane: TFarPlane;
    FFarPlanePainter: TFarPlanePainter;
    // The fangs riding by between the far plane and the play layer
    FFangs: TFangRow;
    FFangPainter: TFangPainter;
    FDynamics: TDynamicScreenRenderer;
    FPads: TPadWorld;
    // The pads of a chase, sent in from beyond the right edge as the road
    // runs; born with the pads, its pools are theirs
    FDrift: TPadDrift;
    FHero: THero;
    FState: TGameState;
    // Original input model: keyboard.pas kept a Key[] state array and the
    // timer POLLED it - commands fired every tick while held. That is what
    // let the hero grab a ledge mid-jump: the held key kept knocking until
    // CanIFly* opened. Reproduced with these flags.
    FHeldLeft, FHeldRight, FHeldJump, FHeldDown, FHeldFire: Boolean;
    FMonsterBullets: TBurst; // the shared enemy burst
    FField: TMonsterField;
    FHeroHealth: Integer;
    FHurtCooldown: Integer;  // brief mercy window after a hit
    // Checkpoint ('StartHeroX/Y' of 2008): where pits and death return
    // the hero on the CURRENT screen. The level's respawn point of the
    // screen when it names one (PinRespawnPoint); else, as in 2008, the
    // entry point - updated on every screen transition and, later, by
    // heroX/heroY triggers. The entry point is no promise of a floor: a
    // hero who came through the door falling comes back falling.
    FCheckpointX, FCheckpointY: Double;
    FGameOverTimer: Integer; // ticks left of the death pause
    FVitals: THudVitals; // the HUD is reborn with the level
    FCharge: THudCharge;
    FMarks: THudMarks;
    FHullBar: THudHullBar;
    FGoRight: THudGoRight;
    FEnergyGauge: THudEnergy;
    FRenderer: PSdlRenderer; // kept for level restarts
    // The frame of the titles' flight goes through a texture; made with a
    // level whose titles fly, nil with any other
    FFrameTarget: TFrameTarget;
    // The sun's flare over the frame of the flight, with the target
    FFlarePainter: TFlarePainter;
    // The world shaken to its frame, and the texture and the grid it is
    // bent through
    FUpheaval: TUpheaval;
    FBendTarget: TFrameTarget;
    FBendMesh: TBendMesh;
    FDiscScene: TDiscScene; // the death of the disc, TEK-R1
    FDiscPainter: TDiscDeathPainter; // of the death under way, nil else
    FDyingDisc: TMonster; // whose death it is
    FDiscSound: THeldSound; // the charge, then the blast
    // TEK-R1 between its two rows of lives, and red-hot after
    FDiscRage: TDiscRage;
    FRagePainter: TDiscRagePainter; // from its shell's loss to its death, nil else
    FRagingDisc: TMonster;
    FRageSound: THeldSound; // the eye gathering its shell
{$IFDEF DEBUGKEYS}
    FInspect: Boolean; // T: show tile name under cursor in the title
    FShowAtlas: Boolean; // F: raw font atlas (orientation check)
    FShowFlight: Boolean; // Z: where the titles' flight is, in the corner
{$ENDIF}
    FMouseGX, FMouseGY: Integer;
    FWindow: PSdlWindow;
    FFont: TMoonFont;
    FMessages: TMessageBoard;
    FBriefing: THudBriefing;
    FShake: TScreenShake;
    FExplosions: TExplosions;
    FBlasts: TObjectList<TBlast>; // the waves of the explosions in flight
    FImpacts: TImpacts;
    FArrivals: TArrivals; // the violet light of the trial's arrivals
    FCannonArt: TCannonArt;
    FCannons: TCannonPair; // the wall cannons of the trial
    FRamArt: TRamArt;
    FRam: TRam; // TEK-R13 of the boss arena
    FRamPainter: TRamPainter;
    // The pads the sweeper's wave knocks off, flying away in flames
    FWrecks: TPadWrecks;
    FWreckPainter: TPadWreckPainter;
    // The shuttle's medkits on the thirds of the heads' lives
    FCapsules: TShuttleCapsules;
    FCapsulePainter: TCapsulePainter;
    // The bunker's shells: on their arcs, on the road
    FShells: TBunkerShells;
    // Where the orbs stopped a shell in the strike of this tick: it bursts
    // there after the strike
    FStoppedShells: TArray<TSdlFPoint>;
    FShellPainter: TShellPainter;
    FRamMedkitPads: TArray<string>; // tags of the hunter's
    FRamTitle: TLocalizedText;
    // The bunker is dead: a death comes back right before the henshin
    FPastBunker: Boolean;
    // Between the heads' wounds and the gauge of the form's charge
    FStoneTank: TStoneTank;
    // From the last of the charge on: the sound, the gauge and the monitor
    // beat with it
    FHeartbeat: THeartbeat;
    // The henshin's scene from the brake of the Ram on, and its darkness
    FEclipse: TEclipseScene;
    FEclipsePainter: TEclipsePainter;
    // After the burst: the hero carried aside, the pads gripped by the orbs,
    // set round the Ram and spun up, the hum of the spin
    FThrow: TThrowScene;
    FThrowPainter: TThrowPainter;
    FThrown: TArray<TThrownPad>;
    FSpinHum: THeldSound;
    // The hull hanging: the orb launcher appears on the road under a shroud of
    // its own; taken, the hull's lives come with it, which only its orbs
    // take
    FOrbLauncher: TOrbLauncherArrival;
    FOrbLauncherSkin: TSpriteSet;
    FOrbLauncherCache: TSpriteCache;
    FOrbLauncherLying: PSdlTexture;
    FOrbLauncherLeft: Single;
    FOrbLauncherShroud: THeroShroud;
    FOrbLauncherShroudPainter: TShroudPainter;
    FHullLives: THullLives;
    FBossBar: TBossBar;
    // How the orb launcher's shots are seen: black orbs riding them
    FOrbShots: TOrbShots;
    // The road of the chase, sliding under the Ram
    FBelt: TBelt;
    // The orb launcher taken, the road runs out: its end, a cliff, comes in
    // with the chase and rides on - the pad carried with it is the floor;
    // the barge hangs a hop past the cliff, the hero's deck over the crater
    // and his checkpoint. Both pads are the level's, nil on a level without
    // them, and so is the painter
    FRoad: TRoadEnd;
    FRoadPainter: TRoadPainter;
    FRoadPad: TPad;
    FBarge: TBargeRide;
    FBargePad: TPad;
    // The facade with the gate at the far end of the road come back, and
    // its lamp; the painter is the level's, as the road's
    FGate: TGate;
    FGatePainter: TGatePainter;
    // The titles over the picture the flight ends on: their clock, from
    // the hull's burst, and what it shows
    FTitles: TTitles;
    FTitlesPainter: THudTitles;
    // The small barges round the barge in the air fight, and their pads in
    // the order the flock knows them; born with the level
    FFlock: TBargeFlock;
    FFlockPads: TArray<TPad>;
    // The medkits the small barges bring, one a barge, and how many came
    // in since the pier was cleared
    FFlockMedkits: TArray<TFlockMedkit>;
    FFlockArrivals: Integer;
    // The fire on the knocked ones, one a barge
    FBargeFire: TBargeFire;
    // The magnet's catch in the air fight: the pad it holds till it seizes
    // it, how far it took that pad on the Ram's last tick - the pad goes
    // that far on the next, before the pads' own tick - the wreck the
    // seized pad is thrown as (-1 - none), whether that wreck has had its
    // chance at the hero, and the hum from the catch to the throw
    FMagnetPad: TPad;
    FMagnetWay: TSdlFPoint;
    FMagnetWreck: Integer;
    FMagnetStruckHero: Boolean;
    // The charge's wash has rocked the main barge: once a charge
    FChargeWashed: Boolean;
    FMagnetHum: THeldSound;
    // What is left of a barge thrown onto the main barge
    FPieces: TBargePieces;
    FPiecePainter: TBargePiecePainter;
    // The end of the flight, from the hull's last life on; what is left of
    // the hull and the fire trailing each piece; the orbs carrying him onto
    // the main barge at the burst, and how far along
    FLanding: TLanding;
    FWreckage: TWreckage;
    FWreckagePainter: TWreckagePainter;
    FWreckFire: TBargeFire;
    FLandingCarry: THoistPath;
    FLandingCarryTicks: Integer;
    FLandingCarries: Boolean;
    // The hint of the hot parts has been typed on this level
    FGlowHintTold: Boolean;
    // The orb launcher is his: a death comes back aboard the barge, the
    // hull hanging, the world moving - point B
    FPastLauncher: Boolean;
    // The air fight has climbed to the door of point C: a death comes back
    // aboard with the hull's lives of that door
    FPastAirDoor: Boolean;
    FRamRumble: THeldSound; // loops while the Ram drives
    FOrbs: THeroOrbs; // the hero's orbs and the charge of the form
    FArmorPings: TArmorPings;
    FScore: Integer;
    // Kill-streak achievement of 2008 (moon.dpr 826-864): kills without
    // the hero taking ANY damage; any hit resets the count to zero.
    FKillStreak: Integer;
    FStreakBonusCount: Integer;
    // Entity triggers fire once per game (tutorial hints must not nag);
    // indexed in step with FLevel.Entities.
    FTriggerFired: TArray<Boolean>;
    FAudio: TSoundBank; // silent when SDL2_mixer.dll is absent
    FHenshin: THenshin; // the ceremony; reborn with the hero
    FShroud: THeroShroud; // the hero's smoke and light; reborn with the hero
    FShroudPainter: TShroudPainter;
    FUptake: TUptake; // what the hero takes in; reborn with the level
    FUptakePainter: TUptakePainter;
    FSphere: TLifeSphere; // the sphere of 200% a level forms; reborn with the level
    FSpherePainter: TLifeSpherePainter;
    FDirector: TEventDirector; // the level's events; reborn with the level
    FScenes: TSceneDirector; // the level's scenes; reborn with the level
    FArena: TPadArena; // the rebuilds of the boss fight; reborn with the level
    // The bonus slot: one reward at a time, spent by right click.
    FBonus: TBonusKind;
    FBonusActivateQueued: Boolean; // right click lands between ticks
    // Set by the first reward spent and kept across levels: until then
    // the HUD slot insists and the award names the mouse button
    FBonusLearned: Boolean;
    FBonusNagTicks: Integer; // until a held reward may be named again
    FMenu: TMoonMenu;
    FLevelLoaded: Boolean;      // 'StartGame' of 2008
    FResumeState: TGameState;   // where Escape-to-menu came from
    FHeldCtrl: Boolean;         // for the fullscreen chord
    FHeldAlt: Boolean;          // Alt+Enter - the industry-standard chord
    FFullscreen: Boolean;
    FDifficulty: TDifficulty;
    // While the trial runs, the right edge is a wall - the fight cannot
    // be skipped by walking out
    FTrial: TGravelTrial;
    FGravelScreen: Integer;  // where the trial rages - spawns pin here
    // The bank of shelves an event sends the trial's medkits down onto;
    // '' - they come down anywhere
    FMedkitBank: string;
    // The monster of the wave the trial ends in, '' - it has none; the bank
    // an event sends its bodies down onto, '' - they come down anywhere
    FWaveMonster: string;
    FWaveBank: string;
    // The trial of the screen is won: the events of the end wait for it
    FTrialDone: Boolean;
    // Ticks the roulette waits for the breakthrough's caption to be read:
    // a reward the last act bought would put it out the very next tick
    FRouletteHeld: Integer;
    // An event has opened the door the level shuts on the hero's screen;
    // a new screen, a restart and a new level shut it again
    FDoorOpened: Boolean;
    // The trial's victory track, played as a sound, and what is left of it
    // in seconds: 0 once it is over, below 0 while there is none
    FVictory: THeldSound;
    FVictoryLeft: Double;
    // The press of the finale: the balconies ride down; shut outside it
    FPress: TPress;
    // What the open sky of the trial lets fall; '' - the sky is shut
    FSkyMonster: string;
    // The fly-ins told while the cannons' scene plays, and the ticks left
    // of the smoke after their blast: they wait for the scene to end
    FHeldFlyIns: TArray<string>;
    FCannonSmoke: Integer;
    FAimedColumn: Integer; // where the aimed gravel on its way comes down
    // 'EndLev'/'ToEndLev' of 2008 (525-528): the boss is dead, the
    // victory track plays, and this many ticks later the next level
    // loads. 0 = idle.
    FEndLevelTimer: Integer;
    FLevels: TArray<TLevelChoice>; // the discovered campaign, in order
    FLevelFile: string;            // which of FLevels is loaded now
    FLevelIndex: Integer; // the same, into FLevels
    FZones: TArray<TCampaignZone>; // every level's, in order
    FCampaign: TCampaignSave;
    // The zone whose snapshot is due, 0 - none: taken once the hero has
    // stood on its screen ZoneSnapTicks, when the shroud of his coming
    // has gone
    FSnapZone: Integer;
    FSnapTicks: Integer;
    FSnapDue: Boolean; // the next frame takes it
    // The track a restart must bring back: the level default or the
    // last changeMusic trigger - NOT the boss rage and NOT the victory
    // sting (triggers fire once and will not replay after a death)
    FCurrentMusic: string;
    procedure HandleScreenTransitions;
    procedure HandlePitFall;
    procedure ArriveOnScreen;
    procedure MoveCheckpoint(ACol, ARow: Integer);
    procedure PinRespawnPoint;
    function BulletStruckWall(const ABullet: TBullet): Boolean;
    function HeroBulletTarget(const ABullet: TBullet): TMonster;
    procedure ResolveHeroBulletHits;
    procedure ResolveMonsterBulletHits;
    function EnemyBulletNear(AX, AY: Single): TBullet;
    function PopEnemyBullet(AX, AY: Single): Boolean;
    function OrbStruckRam(const AFrom, ATo: TSdlFPoint): Boolean;
    procedure BurstStoppedShells;
    function DangerousMonsterAt(AX, AY: Single): TMonster;
    procedure WoundByOrb(const AMonster: TMonster);
    function BlastStoppedAt(AX, AY: Single): Boolean;
    procedure StrikeMonsters(const ABlast: TBlast);
    procedure StrikeHero(const ABlast: TBlast);
    procedure ResolveBlasts;
    function ShardStruck(const AShard: TLiveShard): Boolean;
    procedure ResolveMonsterContact;
    procedure TakeLoot(const AMonster: TMonster);
    procedure FormSphere(ACol, ARow: Integer; ASize: Single);
    procedure ResolveSphereContact;
    procedure GiveSpherePip;
    procedure SettleSphere;
    procedure BeginUptake(const ALook: TUptakeLook; const AMonster: TMonster);
    procedure WarmPickupPictures;
    procedure SpendBullet(const ABullet: TBullet; const AMonster: TMonster);
    procedure SoundArmorHit(AThrewTracer: Boolean);
    procedure ThrowCrashSparks(const ACrash: TPilotCrash);
    procedure PayDodgePrize(const ABoss: TMonster);
    procedure RewardMonsterKill(const AMonster: TMonster);
    procedure BurstPickup(const AMonster: TMonster; const AHeart: TSdlFPoint);
    procedure DrainMonsterEvents;
    procedure CreateHud;
    procedure HurtHero;
    procedure RestartLevel;
    function CrosshairFrame: Integer;
    // The debug keyboard reaches the game through these five and
    // nothing else. All five exist in every build - their BODIES
    // compile away, so no caller needs an ifdef (codestyle 11).
    function HandleDebugKey(AScancode: Integer): Boolean;
    function HandleDebugMenuKey(AScancode: Integer): Boolean;
    procedure UpdateInspectorCaption;
    procedure DrawAtlasOverlay;
    procedure DrawFlightReadout(AAlpha: Double);
{$IFDEF DEBUGKEYS}
    procedure NudgeCrosshair(ADX, ADY: Integer);
    procedure NudgeMinigunMuzzle(ADX, ADY, ADLen: Integer);
    procedure DebugBrowseScreen(ADelta: Integer);
    procedure DebugShowScreen(AScreen: Integer);
    procedure DebugJumpToWork;
    function DebugNextStop: TDebugStop;
    procedure DebugLoadWorkLevel;
    procedure DebugJumpToTrialEnd;
    procedure DebugJumpToRam;
    procedure DebugJumpPastBunker;
    procedure DebugJumpAboard;
    procedure DebugJumpToAirDoor;
    procedure DebugRideToFightEnd;
    procedure DebugJumpToHullEnd;
    procedure DebugHullToNextDoor;
    procedure DebugNextTitlesCue;
    procedure DebugSpendTriggers(AScreen: Integer);
    procedure CycleFontFiltering;
    function SaveScreenPictures(const ADir: string): Integer;
    procedure DumpLevelScreens;
    procedure DebugRebuildPads;
    procedure DebugRestorePads;
    procedure DebugUpheave;
    procedure DebugKillDisc;
{$ENDIF}
    procedure FireScreenTriggers;
    procedure FireTriggersOf(AIndex, AScreen: Integer;
      AGrades: TDifficultyGrades; const ATriggers: TEntityTriggers);
    procedure TickGravelAttack;
    procedure CelebrateBreakthrough(const ANote: string = '');
    procedure PayActCleared(AFinished: Boolean);
    procedure PayFeat(AX, AY: Double);
    procedure PlayVictoryTrack;
    procedure StopVictoryTrack;
    function LetDownFromSky(const AMonsterId: string;
      ALook: TArrivalLook = alPlain): TMonster;
    procedure LetDownMedkit;
    function WaveSideWanted: Integer;
    procedure LetDownWave(AHerald: Boolean);
    procedure ArriveAgain(AGravel: TMonster);
    function HeroColumn: Integer;
    function TrialAct: Integer;
    procedure TellShelves(const AAction: TEventAction);
    procedure BreakCarousel(const ATag: string;
      const ABreakdown: TCarouselBreak);
    procedure LetStraysGo(const AFlock: string);
    procedure SendStraysAway(const AFlock: string);
    procedure FlyInParked(const ATag: string);
    function CannonsScenePlays: Boolean;
    procedure ReleaseHeldFlyIns;
    procedure SendMedkitsOnto(const ABank: string);
    procedure SendWaveOnto(const ABank: string);
    procedure StartPress(const AOrders: TPressOrders; AAct: Integer);
    procedure TellPress(const ACall: TPressCall);
    procedure TellPressRow(const ABank: string; ACall: TShelfCall);
    procedure StartCannons(const AOrders: TCannonOrders; AAct: Integer);
    procedure SpawnGuest(const AOrders: TSpawnOrders; AAct: Integer);
    procedure OpenSky(const AOrders: TSkyFall; AAct: Integer);
    procedure TickCannons;
    procedure TellYieldBank(ACall: TShelfCall);
    procedure LandCannonStrike(const APoint: TSdlFPoint);
    procedure BlowCannons(const ACue: TCannonCue);
    procedure ResolveCannonContact;
    function BulletStruckCannon(const ABullet: TBullet): Boolean;
    procedure StartRam(const AOrders: TRamOrders);
    procedure ResumePastBunker(const AOrders: TRamOrders);
    procedure ResumeAboard(const AOrders: TRamOrders);
    procedure SeatBarge;
    procedure BeginPier;
    procedure ClearPier;
    procedure TickPier(AWay: Double);
    procedure BuildFlock;
    procedure TickFlock;
    procedure TickBargeFire(AWind: Double);
    function FlockPadKnocked(const APad: TPad): Boolean;
    procedure HeelRigs(const APad: TPad; var AStand: TParentStand);
    procedure TickFlockMedkit(AIndex: Integer);
    procedure DropFlockMedkit(AIndex: Integer);
    function HeroStandsOn(const APad: TPad): Boolean;
    function MagnetBarges: TArray<TMagnetBarge>;
    procedure CarryOutMagnet(const ACue: TMagnetCue);
    procedure CarryOutCharge(const ACue: TChargeCue);
    procedure CarryOutDive(const ACue: TDiveCue);
    procedure SmashUnderTheHull;
    function WoundHull: Boolean;
    procedure EndTheFight;
    procedure LetGoOfTheCatch;
    procedure QuenchTheFire;
    procedure CarryHeroAboard;
    function DeckSpot(AX: Single): TSdlFPoint;
    procedure TickLandingCarry;
    procedure TickLanding;
    procedure TickTitles;
    procedure BeginFinale;
    procedure EndTitles;
    procedure CarryOutBreakup(const ACue: TBreakupCue);
    procedure BurstTheHull;
    procedure BlowWreckPiece(AIndex: Integer);
    procedure TickWreckage;
    procedure SmashFlockBarge(AIndex: Integer; const ASpeed: TSdlFPoint);
    procedure ShatterKnockedOnTheAura;
    procedure SprayShrapnel(const AMiddle: TSdlFPoint);
    function OverTheHarbour(const AMiddle: TSdlFPoint): Boolean;
    procedure ResolveRamSweep;
    procedure ResolveRamFire;
    procedure SeizeMagnetBarge(const ACue: TMagnetCue);
    procedure ThrowMagnetBarge(const AAim: TSdlFPoint);
    procedure ResolveThrownBarge;
    function BreakThrownBarge(AOnDeck: Boolean): TSdlFPoint;
    procedure ClearMagnet;
    procedure DozeSpentPier;
    procedure PinPierCheckpoint;
    procedure PlaceAtCheckpoint;
    procedure GiveOrbLauncher;
    function HeroAboard: Boolean;
    function HeroOnTheHarbour: Boolean;
    procedure DockBarge(AWay: Double);
    // The share of the hull's lives spent, 0 to 1; 0 unarmed
    function HullSpent: Single;
    procedure TickHeartbeat;
    procedure TickEclipse;
    procedure StepEclipse;
    procedure BeginEclipse;
    procedure ClearHeroOfHull;
    procedure ClearEclipse;
    procedure BeginMoonRite;
    procedure BurstEclipse;
    procedure TearDark;
    procedure TickThrow;
    procedure TickOrbLauncher;
    procedure LayOrbLauncher;
    function OrbLauncherPose: THeroPose;
    procedure TakeWeapon(const AEffect: TPickupEffectDef);
    procedure CatchHero;
    procedure CallMissingPads(const APath: THoistPath);
    procedure SendOrbs;
    procedure SeizePad(ANumber: Integer);
    procedure BeginVolley;
    procedure HurlPad(ANumber: Integer);
    procedure StrikeHoneycomb;
    procedure BlowPad(ANumber: Integer; const AAt: TSdlFPoint);
    procedure CrumbleHoneycomb;
    procedure ShedWheel;
    function PadsInSight: TArray<TPad>;
    function GripBeams: TArray<TGripBeam>;
    function HullBox: TSdlFRect;
    function EclipseMatter: TMatter;
    function RingProgress: TRingProgress;
    function BeamFoot: TSdlFPoint;
    procedure TickRam;
    procedure TickBelt(AWay: Double);
    procedure StopRamRumble;
    procedure ResolveRamThrowOver;
    procedure ResolveRamContact;
    procedure ResolveWheelContact;
    procedure HurtByRam;
    procedure ResolveRamWave;
    procedure KnockOffPads;
    procedure TickShells(AWay: Single);
    procedure TickShellsAloft;
    function ShellCarrierOf(const APad: TPad): Integer;
    procedure LobAtHisDeck(const AFrom, AFeet: TSdlFPoint);
    procedure ResolveShellContact;
    procedure ResolveRamColumn;
    procedure CallTheShuttle;
    function TryPickMedkitPad(out AMark: TSdlFPoint): Boolean;
    function MedkitWallMark: TSdlFPoint;
    function MedkitAheadMark: TSdlFPoint;
    procedure TickCapsules;
    procedure StandMedkitOn(const AMark: TSdlFPoint);
    function BulletStruckRam(const ABullet: TBullet): Boolean;
    function BulletStruckRamHunter(const ABullet: TBullet): Boolean;
    function BulletStruckRamBarrels(const ABullet: TBullet): Boolean;
    function BulletStruckRamBunker(const ABullet: TBullet): Boolean;
    function CurrentLevelIsLast: Boolean;
    procedure BeginEnding;
    procedure NoteCampaignWon;
    function BonusLevelOpen: Boolean;
    procedure BidFarewell;
    procedure LeaveLevelForMenu;
    procedure DrawEnding(AAlpha: Double);
    procedure HandleEndingClick;
    procedure LeaveEndingForMenu;
    procedure ProcessKillStreak;
    procedure AwardStreakBonus(const ABig, ASmall: string; APoints: Integer);
    procedure StartPlaying;
    procedure PreloadSounds;
    procedure ChangeMusic(const AFileName: string; AFadeSeconds: Single = 0;
      AFadeOutSeconds: Single = 0);
    function HeroRides(const APad: TPad): Boolean;
    function LocateParent(const ATag: string;
      out AStand: TParentStand): Boolean;
    function SceneStage: TSceneStage;
    function SolidUnderPoint(AX, AY: Single): Boolean;
    function PadFooting: TFooting;
    procedure EchoAftershock;
    procedure CureHero;
    procedure RemindOfBonus;
    procedure SpendBonus;
    procedure SaveByBonus;
    procedure GrantMercy(ATicks: Integer);
    function HeroCenter: TSdlFPoint;
    function HeroStandsIn(ACol, ARow: Integer): Boolean;
    function HeroBodyPoints: TBodyPoints;
    function MatterAround: TMatter;
    function CreateOrbs: THeroOrbs;
    procedure CastAura;
    procedure AwardRandomBonus(const ANote: string = '');
    procedure ActivateQueuedBonus;
    procedure AdvanceBriefing;
    procedure DrawHeroInShroud(AShake: TSdlPoint; ASlide, ALift,
      AAlpha: Single);
    procedure DrawHeroSilhouette(AShake: TSdlPoint; ASlide, ALift: Single);
    procedure ClearFrame;
    function HeroLiftAt(AAlpha: Single): Single;
    procedure DrawFarLayers(AAlpha: Double);
    procedure DrawPlayLayers(AAlpha: Double);
    procedure DrawWorld(AAlpha: Double);
    procedure DimBars(AGloom: Single);
    procedure DrawGloom(AGloom: Single);
    procedure TickUpheaval;
    procedure WarmDiscDeath;
    procedure BeginDiscDeath(const ADisc: TMonster);
    procedure TickDiscDeath;
    procedure StrikeDiscBlow;
    procedure ClearDiscDeath;
    procedure BeginDiscRage(const ADisc: TMonster);
    procedure TickDiscRage;
    procedure BreakDiscShell;
    procedure BlazeDisc;
    procedure ClearDiscRage;
    function DiscSeat(AAlpha: Single): TShellSeat;
    function RageShows: Boolean;
    function MarksLight(AAlpha: Single): Single;
    procedure BendIntoDisc(const ABurst: TBurst);
    function BulletStruckDeadDisc(const ABullet: TBullet): Boolean;
    procedure DrawDiscLight(AAlpha: Single);
    procedure DrawDiscDeath(AAlpha: Single);
    procedure DrawDiscBlow(AAlpha: Single);
    procedure DrawHud(AAlpha: Double);
    procedure DrawFinale(AAlpha: Double);
    procedure DrawTitlesSky(AAlpha: Double);
    procedure ClearFrameBlack;
    function FlightEye(AAlpha: Single): TFarPlaneEye;
    function FlightStand(AAlpha: Single): Double;
    function EyeOffsets(AAlpha: Single): TFarPlaneOffsets;
    procedure DrawBackdrop(AAlpha: Single);
    procedure DrawFangs(AAlpha: Single);
    procedure DrawPanels(AAlpha: Single);
    function SkyOrigin(AAlpha: Single): TSdlFPoint;
    function HazeBackdrop(AScreen: Integer): TBackdropView;
    procedure BuildLevel(const AFileName: string);
    procedure LoadLevel(const AFileName: string);
    procedure StartCampaign(const AName: string);
    procedure EnterZone(ANumber: Integer);
    procedure WalkInto(const AZone: TZoneDef);
    procedure ArmZoneWeapon(AScreen: Integer);
    function StageReached(AStage: TZoneStage): Boolean;
    function ZoneHere: Integer;
    procedure NoteZoneReached;
    procedure TickZoneSnap;
    function SnapStillDue: Boolean;
    procedure SnapZone(AAlpha: Double);
    function OpenSpriteSet(const ASetName: string): TSpriteSet;
    function LevelArtSetFile(const AKind: string): string;
    function OpenLevelArtSet(const AKind: string): TSpriteSet;
    procedure AdvanceToNextLevel;
    procedure OpenMenu;
    procedure ResumeGame;
    procedure ReleaseHeldKeys;
    procedure ApplyMenuResult(const AResult: TMenuResult);
    procedure SetFullscreen(AValue: Boolean);
    procedure ToggleFullscreen;
  public
    constructor Create(const AMonsters: TMonsterRegistry;
      const ARenderer: PSdlRenderer; const AWindow: PSdlWindow;
      const ALevels: TArray<TLevelChoice>;
      const AZones: TArray<TCampaignZone>; const AConfig: TGameConfig);
    destructor Destroy; override;
    procedure Update(ADeltaSeconds: Double); override;
    procedure Render(ARenderer: PSdlRenderer; AAlpha: Double); override;
    function Pace: Double; override;
    procedure HandleKey(AScancode: Integer; AAction: TKeyAction;
      AIsRepeat: Boolean); override;
    procedure HandleTextInput(const AText: string); override;
    procedure HandleMouseMove(AX, AY: Integer); override;
    procedure HandleMouseButton(AButton: Integer; ADown: Boolean); override;
    procedure HandleMouseWheel(ANotches: Integer); override;
  end;

implementation

uses
  Winapi.Windows, Winapi.ShellAPI, System.SysUtils, System.Math, System.IOUtils,
  Sdl2.Image, Levels.Pads, Pads.Flights, Game.Space,
  Orbs.Moonrite, Game.Shield, Game.Wheel, Game.Takeoff;

const
  AuthorLinkedInUrl = 'https://www.linkedin.com/in/kusmin-ilia/';
  FontFileName = 'fonty.png';
  // What a frame is cleared to: bare wherever nothing is drawn over it
  FrameBackground: TSdlColor = (R: 10; G: 12; B: 40; A: 255);
  // The sky of the titles' flight: what the frame bares lowered by the
  // pitch
  FlightSky: TSdlColor = (R: 0; G: 0; B: 0; A: 255);
  Unbanked = 0.0; // degrees
  NoDrop = 0.0; // units

  SoundsDir = 'sounds';
  MusicDir = 'music';
  // Verbatim weapon->shot map of moon.dpr 1813-1817, including the
  // quirk of weapon 3 borrowing the pistol bark; the Duplet and the orb launcher
  // are not of 2008
  WeaponShotSounds: array [0..OrbLauncherWeapon] of string =
    ('shoot.wav', 'shootgun.wav', 'granade.wav', 'shoot.wav', 'shoot2.wav',
    'duplet.wav', 'orblauncher.wav');
  PainSoundFile = 'pain.wav';         // hero hit (moon.dpr 751/984)
  PitSoundFile = 'down.wav';          // fell into a pit (780)
  BonusSoundFile = 'bonus.wav'; // the roulette fanfare (1829)
  // Played as the sound volume changes in the menu, to hear the new one
  VolumeSampleSoundFile = 'medic.wav';
  // The boss's armor bursting into his rage: what a machine dies with
  RageBlastSoundFile = 'platform.wav';
  // The death of the disc, tools/sounds/discdeath.py: from the last shot to
  // the blow, the blow, and the eye that looks and goes out
  DiscFallSoundFile = 'discfall.wav';
  DiscBlastSoundFile = 'discblast.wav';
  DiscEyeSoundFile = 'disceye.wav';
  // Its rage, tools/sounds/discrage.py: the whirl, the shell coming off,
  // the eye gathering it, and the blaze
  RageWhirlSoundFile = 'ragewhirl.wav';
  RageBreakSoundFile = 'ragebreak.wav';
  RageGatherSoundFile = 'ragegather.wav';
  RageBlazeSoundFile = 'rageblaze.wav';
  BossCrashSoundFile = 'crash.wav';
  // An arena rebuild: the warning, a pad turning the corner of its
  // flight, two pads docking side by side. The warning is also the Ram's
  // alarm as it backs off before the sweeper bursts.
  PadHumSoundFile = 'padhum.wav';
  PadClickSoundFile = 'padclick.wav';
  PadClackSoundFile = 'padclack.wav';
  // A shelf out all the way: its latch catches
  ShelfLatchSoundFile = 'shelflatch.wav';
  // A bullet on armor: one of the pings, a tracer leaves with a whine
  ArmorHitSounds: array [0..2] of string =
    ('armor1.wav', 'armor2.wav', 'armor3.wav');
  RicochetSoundFile = 'ricochet.wav';
  // A burst of the wall cannons: the hero's own chain gun, one sound for
  // a few rounds
  CannonShotSoundFile = 'shoot2.wav';
  // The Ram: the engine and the cleats on the road while it drives, the
  // brake as it stops, the mast rising out of its well
  RamRumbleSoundFile = 'ramrumble.wav';
  RamHissSoundFile = 'ramhiss.wav';
  RamWhineSoundFile = 'ramwhine.wav';
  // The sweeper's overload bursts as the tank dies, then this low blow
  // and a drone sinking away under it
  SweeperBlastSoundFile = 'sweeperblast.wav';
  // The bunker's lob: the thump of the grenade launcher
  ShellLobSoundFile = 'granade.wav';
  TerminalKeySoundFile = 'terminal.wav';
  // The life sphere: its sparks spiral in; it bursts into the hero
  SphereFormSoundFile = 'sphereform.wav';
  SphereTakeSoundFile = 'spheretake.wav';
  // The double thump of the last of the charge
  HeartbeatSoundFile = 'heartbeat.wav';
  // The pads spinning up in the orbs' grip at the throw, then held at the
  // top
  SpinRiseSoundFile = 'spinrise.wav';
  SpinHoldSoundFile = 'spinhold.wav';
  // The Ram's nose on the road as its front wheel breaks off, and the
  // wheel coming down from its hop
  ScrapeSoundFile = 'scrape.wav';
  WheelLandSoundFile = 'wheelland.wav';
  // A jet catching in a well of the Ram as it takes off, and its jets'
  // roar while it is off the road
  JetFireSoundFile = 'jetfire.wav';
  JetHoverSoundFile = 'jethover.wav';
  // An orb of the orb launcher sinking into a hot part of the Ram
  OrbHitSoundFile = 'orbhit.wav';
  // The Ram's magnet: its hum from the catch of a barge to the throw, and
  // the throw
  MagnetHumSoundFile = 'magnethum.wav';
  MagnetThrowSoundFile = 'magnetthrow.wav';
  // The Ram's honeycomb aloft: falling as the magnet softens, kindling
  // back as it hardens
  HoneycombDownSoundFile = 'honeycombdown.wav';
  HoneycombUpSoundFile = 'honeycombup.wav';
  // The stern mortar rising from behind the Ram's rear block for its turn
  MortarRiseSoundFile = 'mortarrise.wav';
  // The Ram's charge: the alarm with the band at the left edge, the rush
  // in at speed, the brake with the nozzles thrown ahead
  ChargeWarnSoundFile = 'chargewarn.wav';
  ChargeRushSoundFile = 'chargerush.wav';
  ChargeBrakeSoundFile = 'chargebrake.wav';
  // The charge knocks a hero it strikes along its way this hard, units a
  // tick till he lands; its wash rocks the main barge it passes over
  ChargeKnockWay = 2.0;
  ChargeWashDepth = 3.0;
  // The Ram's dive: its jets cut, its fall, its blow on the main barge,
  // its jets catching again
  DiveCutSoundFile = 'divecut.wav';
  DiveFallSoundFile = 'divefall.wav';
  DiveSlamSoundFile = 'diveslam.wav';
  DiveRelightSoundFile = 'diverelight.wav';
  // The dive knocks a hero it strikes aside this hard, and rocks the main
  // barge under it this deep as it lands; the fire of its jets throws a
  // hero it burns aside as hard
  DiveKnockWay = 2.0;
  DiveBlowDepth = 8.0;
  JetFireKnockWay = 2.0;
  // A small barge the dive smashes bursts into the bullets of a fan of
  // 2008, the monsters' own: they wound as theirs do
  ShrapnelFan: TFanShape = (Rows: 4; Cols: 10; BaseSpeed: 3; SpeedSpread: 3);
  // Aloft the mortar's shell climbs this far over its muzzle - which
  // stands near the top of the screen - before it comes down
  AirLobRise = 20.0;
  // The main barge struck by a shell: it rocks a little and is whole
  ShellRockDepth = 4.0;
  // A knocked barge's smoke is carried back by this share of the flight's
  // wind - the world's pace past the barges
  BargeSmokeWindShare = 0.6;
  // A thrown barge wounds a hero whose middle is within this of the way
  // its middle went this tick, once a throw
  ThrownBargeReach = 28.0;
  // It meets the main barge from this far over its deck
  ThrownBargeSlack = 4.0;
  // The main barge struck by a thrown one: how deep it rocks
  BargeBlowDepth = 8.0;
  // The end of the flight: the hull's throe, its burst, the wind of the
  // flight dying as it slows, the main barge coming to rest against the
  // road's edge; the end track in with the hull's burst - its own first
  // bars come from far off, under the blasts
  HullGroanSoundFile = 'hullgroan.wav';
  HullBreakSoundFile = 'hullbreak.wav';
  FlightDownSoundFile = 'flightdown.wav';
  BargeDockSoundFile = 'bargedock.wav';
  EndMusicFile = 'credits.ogg';
  // A piece of the hull blowing up in the series shakes the screen this
  // much; the main barge rocks this deep as the road docks against it
  WreckBlastTrauma = 0.25;
  // A piece fallen lower than this blows up no more: the decks are under
  // it, and the hero's head over the main barge's deck about 320
  WreckBlastFloor = 280.0;
  BargeDockDepth = 3.0;
  BargeDockTrauma = 0.1;
  // The logo of the titles flares this many times over its breathing, and
  // the flash jolts the screen this much
  TitlesFlareStrength = 3.0;
  TitlesFlashTrauma = 0.3;
  // The orbs set him down on the main barge's deck no nearer its ends than
  // this
  LandingDeckInset = 8.0;
  // The barge the magnet held as a wreck at the burst falls this far past
  // the bottom edge
  DroppedWreckFall = 160.0;
  // The pickup the orb launcher comes as, and its frame on the road
  OrbLauncherPickupId = 'weaponOrbLauncher';
  OrbLauncherSetName = 'orblauncher';
  OrbLauncherLyingSprite = 'lying';
  // The pads of the air phase in the level file: the pier - the floor of
  // the road that runs out - and the barge; the road tile's picture, for
  // the pier's tiles
  RoadPadTag = 's13-road';
  BargePadTag = 's13-barge';
  // The small barges of the air fight, numbered from 1 in the level file
  FlockPadTagPattern = 's13-flock-%d';
  // Every this many small barges come in, one brings a medkit on its deck,
  // tagged by its number - whether he gets to it is his affair
  FlockMedkitEvery = 4;
  FlockMedkitTagPattern = 's13-flock-medkit-%d';
  RoadTileSprite = 'tek-road-tile';
  GateSprite = 's13-gate';
  // The grid row of the road, erased as it runs out
  RoadRow = ScreenRows - 1;
  // The checkpoint over a deck hangs this much above it: a hero put there
  // drops onto the deck, no standing on air
  CheckpointDrop = 8.0;

  // Victory sting on boss death; the walk-out timer below carries the
  // hero into the next level while it plays
  VictoryMusicFile = 'win.ogg';
  NoVictoryLeft = -1;
  // 'ToEndLev := 400' of the boss handler (moon.dpr 949): the level is
  // won, the hero lingers this many ticks over the wreckage - about
  // twelve seconds at the real 33 Hz - then the campaign moves on
  LevelEndLingerTicks = 400;
  // The farewell of a level outside the campaign stands this long, about
  // four seconds, before the menu
  FarewellTicks = 130;
  // 'Обычная'/'Сложная'/'Дикая' of 2008: hero hearts at level start
  // (moon.dpr 1714-1716) and the monster-lives multiplier handed to
  // FindMostersOnScreen (1092-1094). AddGravel(0/1/3) joins in the
  // gravel-trial chapter.
  DifficultyHeroHealth: array [TDifficulty] of Integer = (5, 4, 2);
  // A death in the Ram's fight restarts the whole fight: the hero comes
  // back to it whole, bonus and all
  RamRestartHealth = 10;
  // Past the bunker's death a death brings him back with this, on the road
  // right of the middle: the right is his, the machine comes from the left
  PastBunkerHealth = 5;
  PastBunkerHeroX = 352.0;
  // Two seconds on a zone's screen before its snapshot: the shroud of the
  // hero's coming gone
  ZoneSnapTicks = 66;
  // A reward held at this health or less is called to the player: the slot
  // insists and a wound names the reward, no oftener than every
  // BonusNagTicks (15 s)
  BonusNagHealth = 2;
  BonusNagTicks = 495;
  // The health a reward gives, whether it is spent on purpose or at the
  // hero's last breath
  BonusHealthGain = 5;
  // A hero saved by a reward is spared this long after, about 3 s at 33 Hz
  SavedMercyTicks = 100;
  // The sweeper's medkits stand on the road this far from the wall away
  // from the Ram: the middle of a cell
  MedkitWallGap = 16;
  // The bunker's stand on the road this far ahead of the hero, where he
  // runs to keep up
  MedkitAhead = 64;
  // A shell bursting on a deck kicks the pad's wreck as a blast whose wave
  // dies this far off: hard, the pad is right under it
  ShellBurstReach = 48.0;
  ShellBurstTrauma = 0.15;
  // A shell stopped by the orbs bursts on them: this share of the ring
  // goes to dust, the orbs nearest the burst, and every drop of the rain,
  // none farther than this - a third of the ring's length is within some
  // 35 units either way of its middle
  AuraShellShare = 1 / 3;
  AuraBurstReach = 48.0;
  // A barge thrown at the hero, or knocked and falling, shatters on his
  // ring while it holds this many orbs - a third of a cast - and takes a
  // third of it; with fewer it goes through. The thrown one meets the
  // ring this far from his middle: its half height and half a barge's
  // depth.
  AuraHoldsLeast = 20;
  AuraBargeShare = 1 / 3;
  AuraBargeReach = 40.0;
  ThrownBargeRingReach = 44.0;
  // A head of the Ram, or its hull, loses this share of its full lives at
  // most in any second, whatever strikes it - as the disc boss's cap: the
  // explosion's fan and a dense rain are held to it, a gun's fire is
  // under it
  RamDamageCapShare = 0.1;
  RamDamageCapTicks = 33;
  // A shell's burst wounds whoever is near as a tank's blast does
  // (monsters.json, "tank"); it throws no shards
  ShellBlast: TBlastDef = (Radius: 40; Lives: 100; ShardLives: 0);
  DifficultyMonsterLives: array [TDifficulty] of Double = (1.0, 1.5, 2.0);
  // The hull's lives grow slower with the grade than a monster's: the air
  // fight is long, and a death in it replays much of it
  HullLivesShare: array [TDifficulty] of Double = (1.0, 1.25, 1.5);
  // An act of the gravel trial cleared and a head of the Ram killed pay
  // this much: the easier the grade, the sooner a reward comes
  FeatScore: array [TDifficulty] of Integer = (25, 15, 10);
  // The gravel trial ('Атака грейвелов' of 2008).
  // FEMALES on purpose: patrolNoEdgeCheck walks off ledges, so they
  // descend and besiege the hero - edge-checked males would idle on the
  // top platforms. Author's call by live behavior.
  GravelMonsterId = 'gravelFemale';
  MedkitMonsterId = 'medkit';
  // The main-menu track (StartingPhase, moon.dpr 1857). Played at boot;
  // opening the menu MID-game leaves the level music running - verbatim
  MenuMusicFile = 'moon.ogg';

  // Message display times in logic ticks, verbatim moon.dpr call sites:
  TickerPitTicks = 170;      // 'Вы упали в лунку' (781)
  // deathText times live in monst.pas, not yet on hand -
  // TODO: verify against monst.pas (tracked: part 2 review)
  TickerDeathTextTicks = 125;
  BigTitleTicks = 200;       // level title splash (1682)
  TickerStreakTicks = 200;   // kill-streak bonus captions (837/849/860)

  // Damage bookkeeping, values verbatim 2008:
  HurtMercyTicks = 50;      // 'permission': mercy window after any hit
  GameOverDelayTicks = 125; // 'ToGameOverTime': d-frames before restart
  PitDepthY = 450;          // 'Падаем в лунку' below this Y

  // The hero's hitbox for a bullet: his sprite less this much on either
  // side
  HitInset = 8;
  // A blast throws a pickup this many knocks, where it shoves a heavier
  // body half of one: off a ledge from the next cell
  PickupThrow = 2.5;
  // A live shard wounds once it is lower than this under the heart of
  // its blast: below the feet line of the body that blew up
  ShardWoundsBelow = SpriteSize / 2;
  // Armor struck again sooner than this answers thinner (Game.Impacts):
  // the chain gun lands every 5 ticks, a pistol every 15
  RapidHitTicks = 8;
  // At most one ping in this many ticks: a fan of fragments landing at
  // once must not take every channel of the mixer
  ArmorSoundGapTicks = 4;
  // The pings roll dice of their own: Random feeds the game
  ArmorPingSeed = $50696E67; // "Ping"
  CannonSeed = $43616E6E; // "Cann"
  RamSeed = $52616D20; // "Ram "
  StoneTankSeed = $546E6B20; // "Tnk "
  PieceSeed = $50636520; // "Pce "
  WreckageSeed = $5772636B; // "Wrck"

  // The 2008 GL loader displayed a 90-degrees-clockwise atlas correctly
  // (see Render.Font header). If F shows readable glyphs already upright,
  // switch to faUpright - or point FontFileName at the other font file.
  FontOrientation = faRotatedCw;
  // Nearest keeps the hard stepped edge the 2008 font is recognised by;
  // side by side in play, linear bought no visible clarity in exchange.
  FontFiltering = ffNearest;

  // Scancodes beyond Sdl2.Core's basic set
  ScancodeA = 4;
  ScancodeD = 7;
  ScancodeS = 22;
  ScancodeW = 26;

{$IFDEF DEBUGKEYS}
  // The developer keyboard. The numpad carries the two tuners: the
  // minigun muzzle on the arrow cluster (4/6/8/2, +/-), the retired
  // crosshair calibrator on the corners (7/9/1/3).
  ScancodeB = 5;  // trailer frame, bare sky (menu); in play, 50 points at once
  ScancodeF = 9;  // raw font atlas view (orientation check)
  ScancodeG = 10; // summon the defensive aura on the hero
  ScancodeH = 11; // pour the fire rain over the hero's screen
  ScancodeI = 12; // a point of health, up to the cure's cap
  ScancodeJ = 13; // the henshin at once: no boss, no countdown
  ScancodeK = 14; // the suit shed at once: the ring of orbs, suit or none
  ScancodeL = 15; // the burst at once on the hero: no rite, no suit
  ScancodeM = 16; // music mute toggle (trailer capture)
  ScancodeN = 17; // cycle the font filtering (redrawn atlas only)
  ScancodeO = 18; // a third of the lives of the Ram's head at once
  ScancodeP = 19; // every screen's tiles as pictures, for repainting
  ScancodeQ = 20; // the world bent and struck about the crosshair
  ScancodeR = 21; // rebuild the pad group of the hero's screen
  ScancodeT = 23; // tile inspector in the window title
  ScancodeU = 24; // the burst at once in the moon's look: no rite, no suit
  ScancodeV = 25; // trailer frame, centered logo (menu only)
  ScancodeX = 27; // the titles on to a breath before their next cue
  ScancodeY = 28; // fly the pad group of the hero's screen back to its places
  ScancodeZ = 29; // where the titles' flight is, in the corner of the frame
  ScancodePageUp = 75; // browse screens
  ScancodePageDown = 78;
  // A step a press: the trial won, the Ram, past the bunker, aboard, the
  // door of point C, the hull's end
  ScancodeEnd = 77;
  ScancodeKp1 = 89;
  ScancodeKp2 = 90;
  ScancodeKp3 = 91;
  ScancodeKp4 = 92;
  ScancodeKp6 = 94;
  ScancodeKp7 = 95;
  ScancodeKp8 = 96;
  ScancodeKp9 = 97;
  ScancodeKpMinus = 86;
  ScancodeKpPlus = 87;
  // The End key's walk on level 2: the gravel trial, then the Ram's arena;
  // its stops - the trial won, the Ram's entrance, past the bunker, aboard
  WorkLevel = 2;
  TrialScreen = 9;
  RamScreen = 13;
  // The gun a walk to the Ram has taken on screen 10
  DupletPickupId = 'weaponDuplet';
  // How long from point B the fight of the End key's last stop has been
  // on: the one the chase's stand plays the titles after
  DebugFightSeconds = 220;
  // Where the Z key's line stands on the frame
  FlightReadoutLeft = 8;
  FlightReadoutTop = 8;
  FlightReadoutStep = 10;
{$ENDIF}

// Every player-facing string lives in lang\*.json now (part 6): the
// S-keys moved to Localization, call sites fetch them through Tr().
resourcestring
  SSpriteSetMissing = 'Level "%s": declared sprite set "%s" not found';
  SAmbiguousSprites =
    'Level "%s": these sprite names live in more than one declared set.' +
    sLineBreak + 'Qualify them in the palette as set:name.' + sLineBreak +
    '  %s';

const
  // Screen-shake doses (2026 addition), in trauma shares - see
  // Render.Shake for the meter. One exploder is a nudge, a chain of
  // them climbs; the boss's two blasts open at the ceiling. The
  // ceremony's own doses live with it in Game.Henshin.
  ExploderTrauma = 0.4;       // barrel, tank, mount, platform
  BossBlastTrauma = 1.0;      // rage wave and the death double fan
  BonusExplosionTrauma = 0.7; // the bottle-and-fan reward
  AftershockTrauma = 0.3; // each pop of the boss's wreck
  BossCrashTrauma = 0.6; // the boss's ram ending in a wall
  WheelShedTrauma = 0.5; // the Ram's front wheel breaking off
  BargeBlowTrauma = 0.45; // a thrown barge breaking on the main barge
  BargeSmashTrauma = 0.3; // the Ram's charge smashing a small barge
  ChargeWashTrauma = 0.2; // the charge's wash over the main barge
  CannonBlastTrauma = 0.8; // the two wall cannons blowing up together
  DupletShotTrauma = 0.2; // every shot of the Duplet: the kick of the stock
  // The smoke of the cannons' blast hangs over the room about this long:
  // nothing flies in through it and no gravel falls into it
  CannonSmokeTicks = 50;

constructor TMoonGame.Create(const AMonsters: TMonsterRegistry;
  const ARenderer: PSdlRenderer; const AWindow: PSdlWindow;
  const ALevels: TArray<TLevelChoice>;
  const AZones: TArray<TCampaignZone>; const AConfig: TGameConfig);
begin
  inherited Create;
  FMonsters := AMonsters;
  FWindow := AWindow;
  FRenderer := ARenderer;
  FFullscreen := AConfig.Fullscreen;
  FLevels := ALevels;
  FZones := AZones;
  FDifficulty := AConfig.Difficulty;
  // A slot past the zones the levels hold now keeps their last one
  FCampaign := AConfig.Campaign;
  FCampaign.Zone := Min(FCampaign.Zone, Length(FZones));

  // Level-independent subsystems live for the whole process; everything
  // bound to a particular level - including the tile cache, now that it
  // resolves through the level's sprite sets - is born inside LoadLevel.
  FLevelSets := TObjectList<TSpriteSet>.Create(True);
  if FileExists(SpriteSetsDir + 'ui.mset') then
    FUiSet := TSpriteSet.Create(SpriteSetsDir + 'ui.mset');
  if FileExists(SpriteSetsDir + 'weapon.mset') then
    FWeaponSet := TSpriteSet.Create(SpriteSetsDir + 'weapon.mset');
  if FileExists(SpriteSetsDir + 'sky.mset') then
    FSkySet := TSpriteSet.Create(SpriteSetsDir + 'sky.mset');
  FSprites := TSpriteRenderer.Create(ARenderer, FrameWidth, FrameHeight);
  FMonsterBullets := TBurst.Create(ARenderer, 'bull');
  FFont := TMoonFont.Create(ARenderer, FontFileName, FontOrientation,
    FUiSet);
  FFont.Filtering := FontFiltering;
  FMessages := TMessageBoard.Create(FFont, ARenderer, FrameWidth);
  FBriefing := THudBriefing.Create(FFont, ARenderer, FrameWidth);
  FShake := TScreenShake.Create;
  FUpheaval := TUpheaval.Create;
  FDiscScene := TDiscScene.Create(SolidUnderPoint, PadFooting);
  FDiscRage := TDiscRage.Create;
  FRageSound.Channel := -1;
  FDiscSound.Channel := -1;
  FBendTarget := TFrameTarget.Create(ARenderer, FrameWidth, FrameHeight, Unbanked);
  FBendMesh := TBendMesh.Create(FrameWidth, FrameHeight);
  FExplosions := TExplosions.Create(ARenderer, SolidUnderPoint,
    PadFooting, EchoAftershock);
  FBlasts := TObjectList<TBlast>.Create(True);
  FImpacts := TImpacts.Create(SolidUnderPoint);
  FArrivals := TArrivals.Create;
  FCannonArt := TCannonArt.Create(ARenderer);
  FCannons := TCannonPair.Create(FCannonArt, CannonSeed);
  FRamArt := TRamArt.Create(ARenderer);
  FRam := TRam.Create(FRamArt.Body, FRamArt.Wells, RamSeed);
  FRam.CapDamage(RamDamageCapShare, RamDamageCapTicks);
  FRamPainter := TRamPainter.Create(FRamArt, FRam);
  FWrecks := TPadWrecks.Create;
  FWreckPainter := TPadWreckPainter.Create(ARenderer, FWrecks);
  FPieces := TBargePieces.Create(PieceSeed);
  FPiecePainter := TBargePiecePainter.Create(ARenderer, FPieces);
  FLanding := TLanding.Create;
  FWreckage := TWreckage.Create(WreckageSeed);
  FWreckagePainter := TWreckagePainter.Create(ARenderer, FWreckage);
  FWreckFire := TBargeFire.Create(WreckParts);
  FMagnetWreck := -1;
  FMagnetHum.Channel := -1;
  FCapsules := TShuttleCapsules.Create;
  FCapsulePainter := TCapsulePainter.Create(FCapsules);
  FShells := TBunkerShells.Create(RamFloorY);
  FShellPainter := TShellPainter.Create(FShells);
  FStoneTank := TStoneTank.Create(StoneTankSeed);
  FHeartbeat := THeartbeat.Create;
  FEclipse := TEclipseScene.Create;
  FEclipsePainter := TEclipsePainter.Create(ARenderer, FEclipse);
  FThrow := TThrowScene.Create;
  FThrowPainter := TThrowPainter.Create(ARenderer, FThrow);
  FOrbLauncher := TOrbLauncherArrival.Create;
  FOrbLauncherSkin := TSpriteSet.Create(SpriteSetsDir + OrbLauncherSetName + '.mset');
  FOrbLauncherCache := TSpriteCache.Create(ARenderer);
  FOrbLauncherCache.DisableColorKey;
  FOrbLauncherCache.EnableLinearFilter;
  FOrbLauncherCache.AttachSpriteSet(FOrbLauncherSkin);
  FOrbLauncherLying := FOrbLauncherCache.Get(OrbLauncherLyingSprite);
  FHullLives := THullLives.Create;
  FBossBar := TBossBar.Create;
  FHullLives.CapDamage(RamDamageCapShare, RamDamageCapTicks);
  FOrbShots := TOrbShots.Create;
  FBelt := TBelt.Create;
  FRoad := TRoadEnd.Create;
  FGate := TGate.Create;
  FTitles := TTitles.Create;
  FBarge := TBargeRide.Create;
  FOrbs := CreateOrbs;
  FTrial := TGravelTrial.Create;
  FPress := TPress.Create;
  FArmorPings.Dice.Seed := ArmorPingSeed;
  FAudio := TSoundBank.Create(SoundsDir, MusicDir);
  FAudio.SetMusicVolume(AConfig.MusicVolume / VolumeSteps);
  FAudio.SetSoundVolume(AConfig.SoundVolume / VolumeSteps);
  PreloadSounds;
  FVictory.Channel := -1;
  FVictoryLeft := NoVictoryLeft;
  FRamRumble.Channel := -1;
  FSpinHum.Channel := -1;

  var MenuArt: TMenuArt;
  MenuArt.Ui := FUiSet;
  MenuArt.Weapon := FWeaponSet;
  MenuArt.Sky := FSkySet;
  FMenu := TMoonMenu.Create(ARenderer, FSprites, FFont, ALevels, AZones,
    MenuArt);
  FMenu.Campaign := FCampaign;
  FMenu.BonusLevelOpen := BonusLevelOpen;
  FMenu.PreviewFolder := UserZonesFolder;
  FMenu.Difficulty := FDifficulty;
  FMenu.MusicVolume := AConfig.MusicVolume;
  FMenu.SoundVolume := AConfig.SoundVolume;
  FTitlesPainter := THudTitles.Create(ARenderer, FFont, FMenu.Logo, FTitles);
  FState := gsMenu;
  FResumeState := gsMenu;
  FAudio.PlayMusic(MenuMusicFile, mmLoop); // moon.ogg of 2008 (1857)
end;

destructor TMoonGame.Destroy;
begin
  FFlarePainter.Free;
  FFrameTarget.Free;
  // Before the menu: it draws the menu's logo
  FTitlesPainter.Free;
  FMenu.Free;
  // Before the bank: it stops what it holds
  FScenes.Free;
  FAudio.Free;
  FMarks.Free;
  FHullBar.Free;
  FGoRight.Free;
  FEnergyGauge.Free;
  FBendMesh.Free;
  FBendTarget.Free;
  FUpheaval.Free;
  FRagePainter.Free;
  FDiscRage.Free;
  FDiscPainter.Free;
  FDiscScene.Free;
  FShake.Free;
  FOrbs.Free;
  FImpacts.Free;
  FArrivals.Free;
  // The pair before its art
  FCannons.Free;
  FCannonArt.Free;
  // The painters before what they draw
  FPiecePainter.Free;
  FPieces.Free;
  FWreckagePainter.Free;
  FWreckage.Free;
  FWreckFire.Free;
  FLanding.Free;
  FWreckPainter.Free;
  FWrecks.Free;
  FCapsulePainter.Free;
  FCapsules.Free;
  FShellPainter.Free;
  FShells.Free;
  FStoneTank.Free;
  FHeartbeat.Free;
  FEclipsePainter.Free;
  FEclipse.Free;
  FThrowPainter.Free;
  FThrow.Free;
  FOrbLauncherShroudPainter.Free;
  FOrbLauncherShroud.Free;
  FOrbLauncherCache.Free;
  FOrbLauncherSkin.Free;
  FOrbLauncher.Free;
  FBossBar.Free;
  FHullLives.Free;
  FOrbShots.Free;
  FBelt.Free;
  FBarge.Free;
  FBargeFire.Free;
  FFlock.Free;
  FRoadPainter.Free;
  FGatePainter.Free;
  FGate.Free;
  FTitles.Free;
  FRoad.Free;
  FRamPainter.Free;
  FRam.Free;
  FRamArt.Free;
  FBlasts.Free;
  FExplosions.Free;
  FMessages.Free;
  FBriefing.Free;
  FFont.Free;
  FVitals.Free;
  FCharge.Free;
  FHenshin.Free;
  FTrial.Free;
  FPress.Free;
  // Before the shroud, which they feed
  FSpherePainter.Free;
  FSphere.Free;
  FUptakePainter.Free;
  FUptake.Free;
  FShroudPainter.Free;
  FShroud.Free;
  FDirector.Free;
  FArena.Free;
  FField.Free;
  FMonsterBullets.Free;
  FHero.Free;
  FDynamics.Free;
  FFangPainter.Free;
  FFangs.Free;
  FFarPlanePainter.Free;
  FFarPlane.Free;
  FObjects.Free;
  FDrift.Free;
  FPads.Free;
  FTiles.Free;
  FSprites.Free;
  FObjectCache.Free;
  FBackgroundCache.Free;
  FTileCache.Free;
  FLevelSets.Free;
  FUiSet.Free;
  FWeaponSet.Free;
  FSkySet.Free;
  FLevel.Free; // owned here; BuildLevel replaces it
  inherited;
end;

// The dice of the pads' rebuilds, new for every try at a level. Not
// Random: that one feeds the boss's spawn table.
function RollDiceSeed: Cardinal;
begin
  Result := Cardinal(SDL_GetPerformanceCounter);
end;

// The 2008 StartLevel: tear down whatever level was running, build the
// next one, reset every per-run counter. RestartLevel stays the light
// version for death - it keeps the level, this one replaces it.
procedure TMoonGame.BuildLevel(const AFileName: string);
begin
  // Before the level: what it plays and darkens goes with it
  FreeAndNil(FScenes);
  FField.Free;
  FHero.Free;
  FDynamics.Free;
  FFangPainter.Free;
  FFangs.Free;
  FFarPlanePainter.Free;
  FFarPlane.Free;
  FObjects.Free;
  FDrift.Free;
  FPads.Free;
  FTiles.Free;
  FObjectCache.Free;
  FBackgroundCache.Free;
  FTileCache.Free;
  FLevel.Free;
  FField := nil;
  FHero := nil;
  FDynamics := nil;
  FFangPainter := nil;
  FFangs := nil;
  FFarPlanePainter := nil;
  FFarPlane := nil;
  FObjects := nil;
  FDrift := nil;
  FPads := nil;
  FTiles := nil;
  FObjectCache := nil;
  FBackgroundCache := nil;
  FTileCache := nil;
  FLevelSets.Clear; // caches are gone, the sets may follow

  FLevel := TLevel.Create;
  FLevel.LoadFromFile(AFileName);
  FLevelFile := AFileName; // AdvanceToNextLevel keys off this
  FLevelIndex := -1;
  for var i := 0 to High(FLevels) do
    if SameText(FLevels[i].FileName, AFileName) then
      FLevelIndex := i;
  FSnapZone := 0;
  FSnapDue := False;
  // A name the game does not know raises here, not mid-boss
  var PatternName := FLevel.HenshinPattern;
  if PatternName = '' then
    PatternName := DefaultPatternName;
  var Pattern := FindPattern(PatternName);

  FTileCache := TSpriteCache.Create(FRenderer);
  for var SetName in FLevel.SpriteSets do
    FTileCache.AttachSpriteSet(OpenSpriteSet(SetName));

  // Two declared sets sharing a sprite name still resolve - first wins -
  // but silently, so that reordering the declaration would change a
  // picture without changing a palette. Refuse to start instead: the
  // palette should say 'common:pustota' and mean it.
  var Ambiguous := FTileCache.AmbiguousNames(FLevel.TilePalette);
  if Length(Ambiguous) > 0 then
    raise ELevelError.CreateFmt(SAmbiguousSprites,
      [FLevel.Id, string.Join(sLineBreak + '  ', Ambiguous)]);

  FBackgroundCache := TSpriteCache.Create(FRenderer);
  FBackgroundCache.DisableColorKey;
  FBackgroundCache.EnableLinearFilter;
  if FLevel.HasBackdrops then
    FBackgroundCache.AttachSpriteSet(OpenLevelArtSet('backdrops'));
  FTiles := TTileScreenRenderer.Create(FSprites, FTileCache,
    FBackgroundCache, FLevel);

  FObjectCache := TSpriteCache.Create(FRenderer);
  FObjectCache.DisableColorKey;
  FObjectCache.EnableLinearFilter;
  // The level's own objects set comes first; a level whose art is all
  // shared ships none
  if FileExists(LevelArtSetFile('objects')) then
    FObjectCache.AttachSpriteSet(OpenLevelArtSet('objects'));
  for var SetName in FLevel.ObjectSets do
    FObjectCache.AttachSpriteSet(OpenSpriteSet(SetName));
  FObjects := TObjectScreenRenderer.Create(FSprites, FObjectCache, FLevel);
  FFarPlane := TFarPlane.Create(FLevel.FarPlane);
  FFarPlanePainter := TFarPlanePainter.Create(FRenderer, FObjectCache,
    FLevel.FarPlane);
  FFangs := TFangRow.Create(FLevel.FarPlane, RollDiceSeed);
  FFangPainter := TFangPainter.Create(FRenderer, FObjectCache, FFangs);
  // Before the dynamics: their parents may be pads
  FPads := TPadWorld.Create(FSprites, FObjectCache, FLevel, JumpReach,
    RollDiceSeed);
  FDrift := TPadDrift.Create(FPads, FLevel.Id, RollDiceSeed);
  // The air phase's pads, on the level that has them
  FRoadPad := FPads.FindTagged(RoadPadTag);
  FBargePad := FPads.FindTagged(BargePadTag);
  BuildFlock;
  FreeAndNil(FRoadPainter);
  FreeAndNil(FGatePainter);
  if FRoadPad <> nil then
  begin
    FRoadPainter := TRoadPainter.Create(FObjectCache.Get(RoadTileSprite));
    FGatePainter := TGatePainter.Create(FObjectCache.Get(GateSprite), FGate,
      FRoad);
  end;
  FTitles.Arm(FLevel.Titles);
  // The Earth stood in the menu the titles ended on, and in no other
  FMenu.ShowMoon;
  FreeAndNil(FFlarePainter);
  FreeAndNil(FFrameTarget);
  if FLevel.Titles.Flies then
  begin
    FFrameTarget := TFrameTarget.Create(FRenderer, FrameWidth, FrameHeight,
      FLevel.Titles.Path.SteepestBank);
    FFlarePainter := TFlarePainter.Create(FRenderer, FrameWidth, FrameHeight);
  end;
  var World: TDynamicWorld;
  World.LocateParent := LocateParent;
  World.Solid := SolidUnderPoint;
  World.BackdropOf := HazeBackdrop;
  FDynamics := TDynamicScreenRenderer.Create(FRenderer, FLevel, FObjectCache,
    World);

  FHero := THero.Create(FRenderer, FLevel, FPads);
  FreeAndNil(FSpherePainter);
  FreeAndNil(FSphere);
  FreeAndNil(FUptakePainter);
  FreeAndNil(FUptake);
  FreeAndNil(FShroudPainter);
  FreeAndNil(FShroud);
  FShroud := THeroShroud.Create(SolidUnderPoint, RollDiceSeed);
  FShroudPainter := TShroudPainter.Create(FRenderer, FHero.SkinSet,
    HeroShroudFrames(FHero.SkinSet), FHero.Pose, FShroud);
  FreeAndNil(FOrbLauncherShroudPainter);
  FreeAndNil(FOrbLauncherShroud);
  FOrbLauncherShroud := THeroShroud.Create(SolidUnderPoint, RollDiceSeed);
  FOrbLauncherShroudPainter := TShroudPainter.Create(FRenderer, FOrbLauncherSkin,
    [OrbLauncherLyingSprite], OrbLauncherPose, FOrbLauncherShroud);
  FUptake := TUptake.Create(SolidUnderPoint, FShroud.Feed, RollDiceSeed);
  FUptakePainter := TUptakePainter.Create(FRenderer, FUptake);
  FSphere := TLifeSphere.Create(FShroud.Feed, RollDiceSeed);
  FSpherePainter := TLifeSpherePainter.Create(FSphere);
  FreeAndNil(FHenshin);
  var Stage: THenshinStage;
  Stage.Hero := FHero;
  Stage.Audio := FAudio;
  Stage.Messages := FMessages;
  Stage.Shake := FShake;
  Stage.Shroud := FShroud;
  Stage.Rite := FOrbs.Rite;
  Stage.MoonRite := FOrbs.MoonRite;
  Stage.Burst := FOrbs.Burst;
  var Calls: THenshinCalls;
  Calls.Cure := CureHero;
  Calls.GrantMercy := GrantMercy;
  Calls.BeginRite := FOrbs.BeginRite;
  Calls.ShedSuit := FOrbs.ShedSuit;
  Calls.ShedMoonSuit := FOrbs.ShedMoonSuit;
  Calls.Burst := FOrbs.BurstSuit;
  Calls.BeginMoonRite := BeginMoonRite;
  Calls.BurstEclipse := BurstEclipse;
  Calls.TearDark := TearDark;
  FHenshin := THenshin.Create(Stage, Calls);
  FField := TMonsterField.Create(FRenderer, FMonsters, FLevel, FPads,
    FDifficulty, DifficultyMonsterLives[FDifficulty]);
  WarmPickupPictures;
  WarmDiscDeath;
  CreateHud;
  FreeAndNil(FArena);
  FArena := TPadArena.Create(FPads, FLevel.Dynamics, FLevel.PadGroups,
    HeroRides);
  FScenes := TSceneDirector.Create(FLevel.Scenes, FLevel.Dynamics, FPads,
    FAudio, FMessages);
  FreeAndNil(FDirector);
  var Cues: TDirectorCues;
  Cues.ChangeMusic := ChangeMusic;
  Cues.Arena.Engage := FArena.Engage;
  Cues.Arena.Restore := FArena.Restore;
  Cues.Arena.FlyIn := FlyInParked;
  Cues.Shelves := TellShelves;
  Cues.BreakCarousel := BreakCarousel;
  Cues.Strays := LetStraysGo;
  Cues.StraysLeave := SendStraysAway;
  Cues.MedkitsOnto := SendMedkitsOnto;
  Cues.WaveOnto := SendWaveOnto;
  Cues.Cannons := StartCannons;
  Cues.Spawn := SpawnGuest;
  Cues.SkyFall := OpenSky;
  Cues.Press := StartPress;
  Cues.StartScene := FScenes.Start;
  // A function without parameters named alone would be called, not
  // passed: the reference wraps it
  Cues.TrialAct :=
    function: Integer
    begin
      Result := TrialAct;
    end;
  Cues.TrialProgress :=
    function: TTrialProgress
    begin
      Result := FTrial.Progress;
    end;
  Cues.TrialDone :=
    function: Boolean
    begin
      Result := FTrialDone;
    end;
  Cues.VictoryLeft :=
    function: Single
    begin
      Result := FVictoryLeft;
    end;
  // Through the field, not its method: the HUD is reborn with the level
  Cues.GoRight :=
    procedure
    begin
      FGoRight.Show;
    end;
  // Open = the arrow: one action of the level says both
  Cues.OpenDoor :=
    procedure
    begin
      FDoorOpened := True;
      FGoRight.Show;
    end;
  Cues.HeroStands := HeroStandsIn;
  Cues.Energy := FOrbs.FeedEnergy;
  Cues.Respawn := MoveCheckpoint;
  Cues.Sphere := FormSphere;
  Cues.Ram := StartRam;
  Cues.SphereTaken :=
    function: Boolean
    begin
      Result := FSphere.Taken;
    end;
  FDirector := TEventDirector.Create(FLevel.Events, FMessages,
    FLevel.Dynamics, Cues);

  FMonsterBullets.Clear;
  FUpheaval.Clear;
  ClearDiscDeath;
  ClearDiscRage;
  FBossBar.Clear;
  FExplosions.Clear;
  FBlasts.Clear;
  FImpacts.Clear;
  FArrivals.Clear;
  FCannons.Clear;
  FRam.Reset;
  FPastBunker := False;
  FPastLauncher := False;
  FPastAirDoor := False;
  FWrecks.Clear;
  FCapsules.Clear;
  FShells.Clear;
  FStoneTank.Clear;
  FHeartbeat.Stop;
  ClearEclipse;
  FBelt.Clear;
  ClearPier;
  FFarPlane.Clear;
  FFangs.Clear(RollDiceSeed);
  FDrift.Clear(RollDiceSeed);
  StopRamRumble;
  FOrbs.BeginLevel(Pattern);
  FMessages.Clear;
  StopVictoryTrack;
  FHeroHealth := DifficultyHeroHealth[FDifficulty]; // moon.dpr 1714-1716
  FHurtCooldown := 0;
  FCheckpointX := FHero.X;
  FCheckpointY := FHero.Y;
  // Stale-flag hygiene 2008 never had: StartLevel did not reset
  // GravelAttack - a latent bug that could not fire only because death
  // led to the menu. With checkpoint respawn it would be a softlock.
  FTrial.Stop;
  FMedkitBank := '';
  FWaveMonster := '';
  FWaveBank := '';
  FTrialDone := False;
  FRouletteHeld := 0;
  FDoorOpened := False;
  FPress.Shut;
  FSkyMonster := '';
  FHeldFlyIns := [];
  FCannonSmoke := 0;
  FEndLevelTimer := 0;
  FScore := 0;
  FKillStreak := 0;
  FStreakBonusCount := 0;
  FBonus := bkNone;
  FBonusActivateQueued := False;
  FBonusNagTicks := 0;
  FGlowHintTold := False;
  FTriggerFired := nil;
  SetLength(FTriggerFired,
    Length(FLevel.Entities) + Length(FLevel.ScreenTriggers));

  FLevelLoaded := True;
  FMenu.HasActiveGame := True;
end;

// The level from its start: the story before it when it has one
procedure TMoonGame.LoadLevel(const AFileName: string);
begin
  BuildLevel(AFileName);
  if FLevel.IntroText.Current <> '' then
  begin
    FBriefing.Start(Tr(SBriefingHeader), FLevel.IntroText.Current);
    FState := gsIntro;
  end
  else
    StartPlaying;
end;

// A set the level names. An absent one is a broken install, not a
// fallback case - the fallback exists for names, not for whole sets.
// The set joins FLevelSets, which owns it.
function TMoonGame.OpenSpriteSet(const ASetName: string): TSpriteSet;
begin
  var SetFile := SpriteSetsDir + ASetName + '.mset';
  if not FileExists(SetFile) then
    raise ELevelError.CreateFmt(SSpriteSetMissing, [FLevel.Id, ASetName]);

  Result := TSpriteSet.Create(SetFile);
  FLevelSets.Add(Result);
end;

// Backdrops and objects follow the level by convention rather than by
// declaration: one set per assetsDir and kind, named after both
function TMoonGame.LevelArtSetFile(const AKind: string): string;
begin
  Result := SpriteSetsDir + FLevel.AssetsDir + '-' + AKind + '.mset';
end;

function TMoonGame.OpenLevelArtSet(const AKind: string): TSpriteSet;
begin
  Result := OpenSpriteSet(FLevel.AssetsDir + '-' + AKind);
end;

// Opens AUrl in the default browser. Deliberately Windows-only, as is
// the whole runtime (SDL2.dll beside the exe); the platform ifdef lives
// here and nowhere else (codestyle 11).
procedure OpenWebPage(const AUrl: string);
begin
  {$IF Defined(MSWINDOWS)}
  ShellExecute(0, 'open', PChar(AUrl), nil, nil, SW_SHOWNORMAL);
  {$ENDIF}
end;

function TMoonGame.CurrentLevelIsLast: Boolean;
begin
  Result := (FLevels <> nil) and
    SameText(FLevels[High(FLevels)].FileName, FLevelFile);
end;

// The last screen, over the menu's sky: after the titles at the stars, or
// straight from the door out of the last level's last screen
procedure TMoonGame.BeginEnding;
begin
  NoteCampaignWon;
  FState := gsEnding;
  // The campaign is over: nothing to resume behind the last screen, and
  // Escape on the menu after it comes back to the menu
  FResumeState := gsMenu;
  FMenu.HasActiveGame := False;
  FMenu.ShowMain;
  ReleaseHeldKeys;
end;

// The sky as the menu has it at rest - the titles leave it so - and the
// last screen over it, coming in on its cue; the calm green crosshair to
// click with
procedure TMoonGame.DrawEnding(AAlpha: Double);
begin
  ClearFrameBlack;
  FMenu.DrawSky(AAlpha);
  var Level: Single := 1;
  if FTitles.LastShown then
    Level := FTitles.LastLevel(AAlpha);
  FTitlesPainter.DrawLast(Level);
  FHero.DrawCrosshair(FSprites, 1);
end;

procedure TMoonGame.HandleEndingClick;
begin
  if FTitlesPainter.HitsAuthor(FMouseGX, FMouseGY) then
  begin
    // The browser must land in a visible window - fullscreen drops
    // first. SetFullscreen, not ToggleFullscreen: the player did not
    // choose windowed, and the next run must not remember it
    SetFullscreen(False);
    OpenWebPage(AuthorLinkedInUrl);
  end
  else if FTitlesPainter.HitsMainMenu(FMouseGX, FMouseGY) then
    LeaveEndingForMenu;
end;

// Kept whatever campaign comes after: what the end of the game opens
// stays open
procedure TMoonGame.NoteCampaignWon;
begin
  if FCampaign.Complete then
    Exit;
  FCampaign.Complete := True;
  SaveCampaignComplete(UserSettingsFileName);
  FMenu.BonusLevelOpen := BonusLevelOpen;
end;

function TMoonGame.BonusLevelOpen: Boolean;
begin
  Result := FCampaign.Complete and FileExists(BonusLevelFile);
end;

// The last door of a level outside the campaign: a word of farewell, and
// the menu when it has been read
procedure TMoonGame.BidFarewell;
begin
  if FEndLevelTimer > 0 then
    Exit;
  FMessages.ShowBig(Tr(SBonusLevelDone), FarewellTicks);
  FEndLevelTimer := FarewellTicks;
end;

// Nothing to resume behind a level that is over
procedure TMoonGame.LeaveLevelForMenu;
begin
  FState := gsMenu;
  FResumeState := gsMenu;
  FMenu.HasActiveGame := False;
  FMenu.ShowMain;
  ReleaseHeldKeys;
  FAudio.PlayMusic(MenuMusicFile, mmLoop);
end;

// The items come in over the same sky. The end track plays on in the menu
// and the titles' clock with it, till the track is over (EndTitles); any
// other track gives way to the menu's theme
procedure TMoonGame.LeaveEndingForMenu;
begin
  FState := gsMenu;
  FResumeState := gsMenu;
  FMenu.ShowMain;
  if not FAudio.Plays(EndMusicFile) then
    FAudio.PlayMusic(MenuMusicFile, mmLoop);
end;

// The 2008 outer loop was 'while True do begin StartLevel; FreeLevel
// end' with 'LevelNum := LevelNum + 1' between (163): the campaign ran
// in file order. Past the last level 2008 indexed beyond its LevelList
// (undefined ground); we bow out to the menu instead - deviation logged.
procedure TMoonGame.AdvanceToNextLevel;
begin
  for var i := 0 to High(FLevels) - 1 do
    if SameText(FLevels[i].FileName, FLevelFile) then
    begin
      // LoadLevel empties the slot; the campaign hands it back
      var Carried := FBonus;
      LoadLevel(FLevels[i + 1].FileName);
      FBonus := Carried;
      Exit;
    end;
  if FLevelIndex < 0 then
    LeaveLevelForMenu
  else
    OpenMenu;
end;

// The slot is the new campaign's from now on, on its first zone: the old
// one is gone the moment it starts
procedure TMoonGame.StartCampaign(const AName: string);
begin
  FCampaign.Name := AName;
  FCampaign.Zone := 1;
  SaveCampaign(UserSettingsFileName, FCampaign);
  FMenu.Campaign := FCampaign;
  EnterZone(1);
end;

// The hero comes into the zone as a straight run brings him: the first
// zone of a level is the level's start, the story before it and all; any
// other is walked into; a stage of the Ram's fight is set as a death in
// that stage sets it
procedure TMoonGame.EnterZone(ANumber: Integer);
begin
  var Zone := FZones[ANumber - 1];
  var LevelFile := FLevels[Zone.Level].FileName;
  var AtLevelStart := (Zone.Def.Screen = 1) and (Zone.Def.Stage = zsWalk);
  if AtLevelStart then
  begin
    LoadLevel(LevelFile);
    Exit;
  end;
  BuildLevel(LevelFile);
  WalkInto(Zone.Def);
  case Zone.Def.Stage of
    zsRam:
      FHeroHealth := RamRestartHealth;
    zsPastBunker:
      begin
        FPastBunker := True;
        RestartLevel;
      end;
    zsAboard:
      begin
        FPastBunker := True;
        FPastLauncher := True;
        RestartLevel;
      end;
  end;
  NoteZoneReached;
end;

// Through the door of the zone's screen, past the screens before it with
// no walk through them: their events, their track and the charge they gave
// as a straight run leaves them, the last gun it picked up in his hands
procedure TMoonGame.WalkInto(const AZone: TZoneDef);
begin
  FState := gsPlaying;
  FDirector.SettleBefore(AZone.Screen);
  FCurrentMusic := ZoneMusic(FLevel, AZone.Screen, FDifficulty);
  FAudio.PlayMusic(FCurrentMusic, mmLoop);
  FHero.Screen := AZone.Screen;
  ArriveOnScreen;
  FHero.SetScreenX(FCheckpointX);
  FHero.SetY(FCheckpointY);
  ArmZoneWeapon(AZone.Screen);
  FOrbs.Charge(ZoneEnergy(FLevel, AZone.Screen));
  FShroud.Start(EntryLook);
  FMessages.ShowBig(AZone.Title.Current, BigTitleTicks);
end;

procedure TMoonGame.ArmZoneWeapon(AScreen: Integer);
begin
  var GunId := ZoneWeapon(FLevel.Entities, AScreen, FDifficulty, FMonsters);
  if GunId = '' then
    Exit;
  var Gun := FMonsters.Find(GunId).PickupEffect;
  FHero.ApplyWeaponPickup(Gun.WeaponType, Gun.FireCooldown, Gun.BulletSpeed,
    Gun.BulletGravity);
end;

function TMoonGame.StageReached(AStage: TZoneStage): Boolean;
begin
  case AStage of
    zsPastBunker:
      Result := FPastBunker;
    zsAboard:
      Result := FPastLauncher;
  else
    Result := True;
  end;
end;

// The furthest zone that begins where the hero is: on his screen and, on
// the Ram's, at the stage the fight has come to; 0 - none begins here
function TMoonGame.ZoneHere: Integer;
begin
  Result := 0;
  for var i := 0 to High(FZones) do
    if (FZones[i].Level = FLevelIndex) and
      (FZones[i].Def.Screen = FHero.Screen) and
      StageReached(FZones[i].Def.Stage) then
      Result := i + 1;
end;

// The zone the hero has come into: the slot's furthest moves up to it and
// is written at once - a crash loses nothing; a zone played again moves
// nothing
procedure TMoonGame.NoteZoneReached;
begin
  var Zone := ZoneHere;
  if Zone = 0 then
    Exit;
  FSnapZone := Zone;
  FSnapTicks := ZoneSnapTicks;
  FSnapDue := False;
  if Zone <= FCampaign.Zone then
    Exit;
  FCampaign.Zone := Zone;
  SaveCampaignZone(UserSettingsFileName, Zone);
  FMenu.Campaign := FCampaign;
  FMessages.AddTicker(Tr(SProgressSaved), TickerNoticeTicks);
end;

// The snapshot waits out the shroud of his coming on the zone's screen,
// and of his revival after a death; a hero gone from it takes none
procedure TMoonGame.TickZoneSnap;
begin
  if (FSnapZone = 0) or (FState <> gsPlaying) then
    Exit;
  if FHero.Dead then
  begin
    FSnapTicks := ZoneSnapTicks;
    FSnapDue := False;
    Exit;
  end;
  if ZoneHere <> FSnapZone then
  begin
    FSnapZone := 0;
    FSnapDue := False;
    Exit;
  end;
  Dec(FSnapTicks);
  FSnapDue := FSnapTicks <= 0;
end;

// The tick that made it due may have walked him out or killed him
function TMoonGame.SnapStillDue: Boolean;
begin
  Result := (FSnapZone > 0) and (FState = gsPlaying) and not FHero.Dead and
    (ZoneHere = FSnapZone);
end;

// AWidth x AHeight must be the target's own size: nil reads all of it
function SaveTargetAsPng(ARenderer: PSdlRenderer; AWidth, AHeight: Integer;
  const AFileName: string): Boolean;
begin
  var Surface := SDL_CreateRGBSurfaceWithFormat(0, AWidth, AHeight, 32,
    SdlPixelFormatAbgr8888);
  if Surface = nil then
    Exit(False);
  try
    if SDL_RenderReadPixels(ARenderer, nil, SdlPixelFormatAbgr8888,
      Surface.Pixels, Surface.Pitch) <> 0 then
      Exit(False);
    Result := IMG_SavePNG(Surface, PAnsiChar(SdlText(AFileName))) = 0;
  finally
    SDL_FreeSurface(Surface);
  end;
end;

// The play layers of the frame, with no HUD, at twice the frame whatever
// the window: the picture of the zone in the menu's list. One that fails
// leaves the one before, or none
procedure TMoonGame.SnapZone(AAlpha: Double);
const
  SnapScale = 2;
begin
  if not FSnapDue then
    Exit;
  FSnapDue := False;
  if not SnapStillDue then
    Exit;
  var FileName := TPath.Combine(UserZonesFolder,
    Format(ZonePreviewFileFmt, [FSnapZone]));
  FSnapZone := 0;
  ForceDirectories(UserZonesFolder);
  var Width := FrameWidth * SnapScale;
  var Height := FrameHeight * SnapScale;
  var Target := SDL_CreateTexture(FRenderer, SdlPixelFormatAbgr8888,
    SdlTextureAccessTarget, Width, Height);
  if Target = nil then
    Exit;
  try
    if SDL_SetRenderTarget(FRenderer, Target) <> 0 then
      Exit;
    // A target switch resets the logical size to the texture's own; the
    // switch back restores the frame's
    SDL_RenderSetLogicalSize(FRenderer, FrameWidth, FrameHeight);
    ClearFrame;
    DrawFarLayers(AAlpha);
    DrawPlayLayers(AAlpha);
    SaveTargetAsPng(FRenderer, Width, Height, FileName);
  finally
    SDL_SetRenderTarget(FRenderer, nil);
    SDL_DestroyTexture(Target);
  end;
end;

// Keys released while the game does not listen never reach it; a stale
// held flag would sprint the hero the moment it listens again
procedure TMoonGame.ReleaseHeldKeys;
begin
  FHeldLeft := False;
  FHeldRight := False;
  FHeldJump := False;
  FHeldDown := False;
  FHeldFire := False;
end;

procedure TMoonGame.OpenMenu;
begin
  FResumeState := FState;
  FState := gsMenu;
  ReleaseHeldKeys;
  FMenu.ShowMain;
  // Level music keeps playing under the menu - verbatim 2008 behavior.
  // The victory track is a sound of the world: it waits, or the events
  // timed to its end would come late
  if FScenes <> nil then
    FScenes.Pause;
  FAudio.PauseHeld(FVictory);
  FAudio.PauseHeld(FRamRumble);
  FAudio.PauseHeld(FSpinHum);
  FAudio.PauseHeld(FDiscSound);
  FAudio.PauseHeld(FRageSound);
  // The titles go by their track: it waits with them
  if FTitles.Running then
    FAudio.PauseMusic(0);
end;

// Back from the menu to where Escape came from; a scene waits there
procedure TMoonGame.ResumeGame;
begin
  FState := FResumeState;
  if FState <> gsPlaying then
    Exit;
  if FScenes <> nil then
    FScenes.Resume;
  FAudio.ResumeHeld(FVictory);
  FAudio.ResumeHeld(FRamRumble);
  FAudio.ResumeHeld(FSpinHum);
  FAudio.ResumeHeld(FDiscSound);
  FAudio.ResumeHeld(FRageSound);
  if FTitles.Running then
    FAudio.ResumeMusic(0);
end;

procedure TMoonGame.SetFullscreen(AValue: Boolean);
begin
  FFullscreen := AValue;
  if FFullscreen then
    SDL_SetWindowFullscreen(FWindow, SdlWindowFullscreenDesktop)
  else
    SDL_SetWindowFullscreen(FWindow, 0);
end;

procedure TMoonGame.ToggleFullscreen;
begin
  SetFullscreen(not FFullscreen);
  SaveWindowFullscreen(UserSettingsFileName, FFullscreen);
end;

procedure TMoonGame.ApplyMenuResult(const AResult: TMenuResult);
begin
  case AResult.Command of
    mcNewCampaign:
      StartCampaign(AResult.CampaignName);
    mcPlayZone:
      EnterZone(AResult.Zone);
    mcBonusLevel:
      LoadLevel(BonusLevelFile);
    mcResume:
      ResumeGame;
    mcToggleFullscreen:
      ToggleFullscreen;
    mcSetDifficulty:
      begin
        // Takes effect where the field is reborn: level load or restart
        // (2008 applied per screen - see the menu hint deviation)
        FDifficulty := AResult.Difficulty;
        SaveGameDifficulty(UserSettingsFileName, FDifficulty);
      end;
    mcSetLanguage:
      begin
        // Dictionary first, THEN the menu: the Language setter rebuilds
        // captions through Tr and must read the new words. Menu and HUD
        // switch live; level texts follow on the next load (part 6.3).
        LoadLanguage(AResult.Language);
        SaveGameLanguage(UserSettingsFileName, AResult.Language);
        FMenu.Language := AResult.Language;
      end;
    mcSetMusicVolume:
      begin
        FAudio.SetMusicVolume(AResult.Volume / VolumeSteps);
        SaveMusicVolume(UserSettingsFileName, AResult.Volume);
      end;
    mcSetSoundVolume:
      begin
        FAudio.SetSoundVolume(AResult.Volume / VolumeSteps);
        SaveSoundVolume(UserSettingsFileName, AResult.Volume);
        FAudio.Play(VolumeSampleSoundFile);
      end;
    mcQuit:
      RequestQuit;
  end;
end;

// A new level starts with a fresh HUD: no animation carried over from
// the last one, the charge empty along with the score
procedure TMoonGame.CreateHud;
begin
  FreeAndNil(FVitals);
  FreeAndNil(FCharge);
  FreeAndNil(FMarks);
  FreeAndNil(FHullBar);
  FreeAndNil(FGoRight);
  FreeAndNil(FEnergyGauge);
  FVitals := THudVitals.Create(FRenderer);
  FCharge := THudCharge.Create(FRenderer, FrameWidth);
  FMarks := THudMarks.Create(FRenderer);
  FHullBar := THudHullBar.Create(FFont, FRenderer, Tr(SHullArmour));
  FGoRight := THudGoRight.Create(FRenderer);
  FEnergyGauge := THudEnergy.Create(FRenderer);
end;

// The checkpoint on the cell ACol, ARow, columns and rows from 1 as a
// placement's: the hero's corner and feet line, as THero.PlaceAtCell
// puts the start. The hero himself is not moved.
procedure TMoonGame.MoveCheckpoint(ACol, ARow: Integer);
begin
  FCheckpointX := (ACol - 1) * TileSize;
  FCheckpointY := ARow * TileSize;
end;

// The level's respawn point of the hero's screen becomes the
// checkpoint: it has the last word, over the entry point of 2008 and
// over what a heroX / heroY trigger wrote. A screen without one keeps
// those. The hero himself is not moved.
procedure TMoonGame.PinRespawnPoint;
var
  Point: TRespawnPoint;
begin
  if not FLevel.TryFindRespawn(FHero.Screen, Point) then
    Exit;
  MoveCheckpoint(Point.X, Point.Y);
end;

// The hero has just landed on a new screen: pin the checkpoint - the
// landing spot or, when the level names one, the screen's respawn point;
// pits and death return there -, drop what never crosses a door - bullets
// (verbatim moon.dpr 1089-1090: no shooting backwards through it) and
// the positional popups - then greet the arrival. Triggers fire even
// for a debug browse ('no fire rain' of review round five).
procedure TMoonGame.ArriveOnScreen;
begin
  FCheckpointX := FHero.X;
  FCheckpointY := FHero.Y;
  FUpheaval.Clear;
  ClearDiscDeath;
  FOrbs.Arrive;
  FHero.Bullets.Clear;
  FOrbShots.Clear;
  FMonsterBullets.Clear;
  FExplosions.Clear;
  FBlasts.Clear;
  FImpacts.Clear;
  FArrivals.Clear;
  FCannons.Clear;
  FRam.Clear;
  FWrecks.Clear;
  FCapsules.Clear;
  FShells.Clear;
  FStoneTank.Clear;
  FBelt.Clear;
  // A door out of the arena: the whole road again
  FPastLauncher := False;
  FPastAirDoor := False;
  ClearPier;
  FFarPlane.Clear;
  FFangs.Clear(RollDiceSeed);
  FDrift.Clear(RollDiceSeed);
  StopRamRumble;
  FUptake.Settle;
  SettleSphere;
  FShroud.LeaveMotes;
  FMessages.ClearPopups;
  FGoRight.Hide;
  FDoorOpened := False;
  FireScreenTriggers;
  PinRespawnPoint;
  NoteZoneReached;
end;

procedure TMoonGame.HandleScreenTransitions;
begin
  // The sides of the screen, or of the room of a level played in a part
  // of it
  var Room := FLevel.Room;
  // The door of 2008 sat at x > 512-33: 33 short of the right side
  var RightDoorX := Room.Right - 33;
  if FHero.X < Room.Left + 2 then
    FHero.SetScreenX(Room.Left + 2); // no way back - the 2008 doors open one way
  if FHero.X <= RightDoorX then
    Exit;

  // Transition blocked while the gravel trial runs, while the level
  // keeps the door shut and for the dead; land at x=4 - ArriveOnScreen
  // pins the checkpoint
  var DoorShut := FLevel.DoorShutOn(FHero.Screen) and not FDoorOpened;
  if not FTrial.Active and not DoorShut and not FHero.Dead then
  begin
    if FHero.Screen < FLevel.ScreenCount then
    begin
      var LeftX := FHero.X;
      var LeftY := FHero.Y;
      FHero.Screen := FHero.Screen + 1;
      FHero.SetScreenX(Room.Left + 4);
      // The rite crosses by the door's step before the new screen is
      // greeted: a trigger there may begin a rite of its own, and that
      // one has crossed nothing. A trigger that moves the hero is a leap
      // to the rite, and it knows leaps.
      FOrbs.CarryRite(FHero.X - LeftX, FHero.Y - LeftY);
      ArriveOnScreen;
      // A floor lower than the one he left: standing, he would hang over it
      FHero.LookDown;
      // The aura crosses with him, by the door's step and that of a
      // trigger of the new screen: a leap would fly the orbs after him
      FOrbs.CarryAura(FHero.X - LeftX, FHero.Y - LeftY);
      Exit;
    end;
    if CurrentLevelIsLast then
    begin
      // The 2008 door out of the last screen called GameFree - the game
      // ENDED by walking out. Same door, kinder farewell (part 5.4).
      BeginEnding;
      Exit;
    end;
    if FLevelIndex < 0 then
      BidFarewell;
  end;

  // A closed door is a wall. Refusing only the transition let the hero
  // walk on past x=512 - on the gravel screen through the floor-level
  // gap in the right wall, into off-grid air and down the pit. He waits
  // at the threshold until the breakthrough opens the door; the last
  // screen of a mid-campaign level stays closed, its exit is the boss.
  FHero.SetScreenX(RightDoorX);
end;

// 'Падаем в лунку' verbatim: the pit returns the hero to the
// checkpoint and takes one life. In 2008 the checkpoint was the screen's
// entry point alone; a level's respawn point now comes first - a named
// deviation: a hero who entered a screen falling into its pit fell
// there again and again, to his death and after it.
procedure TMoonGame.HandlePitFall;
begin
  if (FHero.Y > PitDepthY) and not FHero.Dead then
  begin
    FHero.SetScreenX(FCheckpointX);
    FHero.SetY(FCheckpointY);
    FShroud.Start(PitLook);
    // Past the hull's burst, and while the disc dies, the pit only brings
    // him back
    if FLanding.Running or FDiscScene.Spares then
      Exit;
    FMessages.AddTicker(Tr(SFellIntoPit), TickerPitTicks);
    FAudio.Play(PitSoundFile); // the pit plays down.wav, not pain (780)
    HurtHero;
  end;
end;

// Entity and screen triggers of the CURRENT screen: location titles,
// captions and tutorial hints. Each fires once per game - a hint that nags
// on every backtrack stops being a hint. The 2008 '_string:' hints ran as a
// marquee; here they type out in the comm terminal.
procedure TMoonGame.FireScreenTriggers;
begin
  for var i := 0 to High(FLevel.Entities) do
    FireTriggersOf(i, FLevel.Entities[i].Screen, FLevel.Entities[i].Grades,
      FLevel.Entities[i].Triggers);
  for var i := 0 to High(FLevel.ScreenTriggers) do
    FireTriggersOf(Length(FLevel.Entities) + i, FLevel.ScreenTriggers[i].Screen,
      FLevel.ScreenTriggers[i].Grades, FLevel.ScreenTriggers[i].Triggers);
end;

// AIndex - the place of the trigger in FTriggerFired
procedure TMoonGame.FireTriggersOf(AIndex, AScreen: Integer;
  AGrades: TDifficultyGrades; const ATriggers: TEntityTriggers);
begin
  if AScreen <> FHero.Screen then
    Exit;
  if FTriggerFired[AIndex] then
    Exit;

  // A trigger filtered out by the difficulty grade is silent - a
  // hard-only trial must not arm on normal
  if not (FDifficulty in AGrades) then
    Exit;
  if (ATriggers.BigMessage.Current = '') and
     (ATriggers.SmallMessage.Current = '') and
     (ATriggers.HintText.Current = '') and
     (ATriggers.ChangeMusic = '') and
     not ATriggers.HasHeroX and not ATriggers.HasHeroY and
     not ATriggers.HasGravelBoss then
    Exit;

  FTriggerFired[AIndex] := True;
  FMessages.ShowBig(ATriggers.BigMessage.Current, BigMessageTicks);
  FMessages.AddTicker(ATriggers.SmallMessage.Current, TickerNoticeTicks);
  FMessages.StartTerminal(Tr(STerminalHeader), ATriggers.HintText.Current);
  // The changeMusic field of level JSON waited since part 1 for a
  // player to exist - here it is (empty name is a no-op inside)
  ChangeMusic(ATriggers.ChangeMusic);
  // 'Сменить X/Y герою' of 2008 (884-898): the trigger relocates the
  // hero by CELL number (value*32, no off-by-one - raw as the original
  // did it) and writes the checkpoint for its axis. Death and pits now
  // return to the tunnel entrance, not to the start of the level.
  // SetY drops into a fall - no standing on air (deviation 5).
  if ATriggers.HasHeroX then
  begin
    FHero.SetScreenX(ATriggers.HeroX * TileSize);
    FCheckpointX := FHero.X;
    // A heroY of the same screen may have already settled the hero
    // at an intermediate X where the ground verdict was meaningless
    // (screen 7 pairs them) - settle again at the final spot
    FHero.SettleOnGround;
  end;
  if ATriggers.HasHeroY then
  begin
    FHero.SetY(ATriggers.HeroY * TileSize);
    FCheckpointY := FHero.Y;
  end;
  // 'Атака грейвелов' (955-971): one message armed BOTH the gravel
  // rain and the transformation, and the ceremony fired INSTANTLY.
  // Verbatim: no countdown here - the first wave of orbs must open the
  // scene; the 3..2..1 prelude stays boss-only.
  if ATriggers.HasGravelBoss then
  begin
    // The batch of one act lives in the level JSON, split by difficulty
    // there (15/25/40 for level2) - the game only picks its grade; so
    // does the count of the wave the trial may end in
    FWaveMonster := '';
    if ATriggers.HasFinale then
    begin
      FWaveMonster := ATriggers.Finale.MonsterId;
      FTrial.Start(ATriggers.GravelBatch.ForGrade(FDifficulty),
        ATriggers.Finale.Count.ForGrade(FDifficulty), ATriggers.Finale.Alive);
    end
    else
      FTrial.Start(ATriggers.GravelBatch.ForGrade(FDifficulty));
    FGravelScreen := FHero.Screen;
    FHenshin.Start;
  end;
end;

function TMoonGame.LetDownFromSky(const AMonsterId: string;
  ALook: TArrivalLook): TMonster;
begin
  Result := FField.SpawnFromSky(AMonsterId, FGravelScreen);
  FArrivals.Add(Result.X + SpriteSize / 2, ALook);
end;

// A gravel of the trial back from the side or the pit, in the violet
// light, to walk off whichever way the dice say
procedure TMoonGame.ArriveAgain(AGravel: TMonster);
begin
  FArrivals.Add(AGravel.X + SpriteSize / 2);
  AGravel.HeadRandomly;
end;

// Over a shelf of the bank an event named, when one did - the hero has
// to climb for it
procedure TMoonGame.LetDownMedkit;
var
  ShelfX: Double;
begin
  if not FPads.TryPickBankMiddle(FMedkitBank, ShelfX) then
  begin
    LetDownFromSky(MedkitMonsterId);
    Exit;
  end;
  var Column := Trunc(ShelfX / SpriteSize);
  var Born := FField.SpawnFromSkyOver(MedkitMonsterId, FGravelScreen, Column);
  FArrivals.Add(Born.X + SpriteSize / 2);
end;

// The half of the room with fewer bodies of the wave alive: below 0 the
// left, above 0 the right, 0 when they are even
function TMoonGame.WaveSideWanted: Integer;
begin
  Result := 0;
  for var Monster in FField.Monsters do
  begin
    if (Monster.Screen <> FGravelScreen) or (Monster.Life <> mlAlive) or
      (Monster.Def.Id <> FWaveMonster) then
      Continue;
    if Monster.X + SpriteSize / 2 < ScreenWidth / 2 then
      Inc(Result)
    else
      Dec(Result);
  end;
end;

// Over a shelf of the bank an event named, on the side with fewer of the
// wave; anywhere when it named none. The bank may be the press's top row.
procedure TMoonGame.LetDownWave(AHerald: Boolean);
var
  ShelfX: Double;
begin
  var Look := alPlain;
  if AHerald then
    Look := alHerald;
  // The press brings its top row out for the newcomer, and waits for it
  TellPress(FPress.Arrive(FWaveBank));
  if not FPads.TryPickBankMiddle(FWaveBank, WaveSideWanted, ShelfX) then
  begin
    LetDownFromSky(FWaveMonster, Look);
    Exit;
  end;
  var Column := Trunc(ShelfX / SpriteSize);
  var Born := FField.SpawnFromSkyOver(FWaveMonster, FGravelScreen, Column);
  FArrivals.Add(Born.X + SpriteSize / 2, Look);
end;

// The column over the middle of the hero, kept inside the walls of the
// room
function TMoonGame.HeroColumn: Integer;
const
  FirstColumn = 1;
  LastColumn = ScreenCols - 2;
begin
  Result := Trunc(HeroCenter.X / SpriteSize);
  if Result < FirstColumn then
    Result := FirstColumn
  else if Result > LastColumn then
    Result := LastColumn;
end;

function TMoonGame.TrialAct: Integer;
begin
  Result := 0;
  if FTrial.Active then
    Result := FTrial.Act;
end;

// The order from the farthest shelf to the hero reads where he stands
// now
procedure TMoonGame.TellShelves(const AAction: TEventAction);
var
  Command: TShelfCommand;
begin
  Command := Default(TShelfCommand);
  Command.Call := scWake;
  if AAction.Kind = eaShelvesSleep then
    Command.Call := scSleep;
  Command.Run := AAction.Shelves;
  Command.SpareHero := AAction.SpareHero;
  FPads.TellBank(AAction.Target, Command, AAction.Telling, HeroCenter.X);
end;

procedure TMoonGame.BreakCarousel(const ATag: string;
  const ABreakdown: TCarouselBreak);
begin
  FPads.TryBreakCarousel(ATag, ABreakdown.HaltSeconds, ABreakdown.StepSeconds);
end;

procedure TMoonGame.LetStraysGo(const AFlock: string);
begin
  FPads.TryLaunchFlock(AFlock);
end;

procedure TMoonGame.SendStraysAway(const AFlock: string);
begin
  FPads.TryDismissFlock(AFlock);
end;

// The level lets no tag name both a carousel and a pad group. Told while
// the cannons blow themselves up, the pads wait for the smoke to clear.
procedure TMoonGame.FlyInParked(const ATag: string);
begin
  if CannonsScenePlays then
  begin
    FHeldFlyIns := FHeldFlyIns + [ATag];
    Exit;
  end;
  if not FPads.TryFlyInCarousel(ATag) then
    FArena.FlyIn(ATag);
end;

function TMoonGame.CannonsScenePlays: Boolean;
begin
  Result := FCannons.Leaving or (FCannonSmoke > 0);
end;

procedure TMoonGame.ReleaseHeldFlyIns;
begin
  if FCannonSmoke > 0 then
    Dec(FCannonSmoke);
  if CannonsScenePlays then
    Exit;
  var Held := FHeldFlyIns;
  FHeldFlyIns := [];
  for var Tag in Held do
    FlyInParked(Tag);
end;

procedure TMoonGame.SendMedkitsOnto(const ABank: string);
begin
  FMedkitBank := ABank;
end;

procedure TMoonGame.SendWaveOnto(const ABank: string);
begin
  FWaveBank := ABank;
end;

// The press is the act's, as the sky is: once that act is over it stays
// shut
procedure TMoonGame.StartPress(const AOrders: TPressOrders; AAct: Integer);
begin
  if TrialAct <> AAct then
    Exit;
  FPress.Start(AOrders.Rows, PressBeatTicks(AOrders.EverySeconds));
end;

procedure TMoonGame.TellPress(const ACall: TPressCall);
begin
  for var Bank in ACall.Sleep do
    TellPressRow(Bank, scSleep);
  for var Bank in ACall.Wake do
    TellPressRow(Bank, scWake);
end;

// No mercy on the press: a row goes in under the hero too - the row under
// him has just come out
procedure TMoonGame.TellPressRow(const ABank: string; ACall: TShelfCall);
var
  Command: TShelfCommand;
begin
  Command := Default(TShelfCommand);
  Command.Call := ACall;
  Command.Run.Kind := pgHold;
  FPads.TellBank(ABank, Command, Default(TBankTelling), HeroCenter.X);
end;

// The act the event names, or the one the trial is in: a delayed event
// may fire after its act is over, and then the scene of the end plays at
// once
procedure TMoonGame.StartCannons(const AOrders: TCannonOrders; AAct: Integer);
begin
  var Act := AAct;
  if Act = 0 then
    Act := TrialAct;
  FCannons.Start(AOrders, Act);
end;

// The body belongs to the act the event waits for: once that act is over
// there is no one to let in
procedure TMoonGame.SpawnGuest(const AOrders: TSpawnOrders; AAct: Integer);
begin
  if TrialAct <> AAct then
    Exit;
  FField.SpawnInLane(AOrders, FGravelScreen);
end;

// The sky is the act's, as a guest is: once that act is over it stays shut
procedure TMoonGame.OpenSky(const AOrders: TSkyFall; AAct: Integer);
begin
  if TrialAct <> AAct then
    Exit;
  FSkyMonster := AOrders.MonsterId;
  FTrial.OpenSky(AOrders.EverySeconds);
end;

// A tick of the gravel trial, called every tick while it runs - even over
// the hero's corpse, like the rest of the timer. Game.Trial holds the
// rules; here its cue is carried out on the field. Once the last act is
// through, the breakthrough opens the right edge again.
procedure TMoonGame.TickGravelAttack;
begin
  if not FTrial.Active then
    Exit;

  for var Returned in FField.ReturnSideStrays(GravelMonsterId, FGravelScreen) do
    ArriveAgain(Returned);
  // A body of the wave out of the room would hold the gate forever: it
  // comes back as a gravel does
  if FWaveMonster <> '' then
    for var Returned in FField.ReturnSideStrays(FWaveMonster, FGravelScreen) do
      ArriveAgain(Returned);
  // Released before the room is asked: a carousel let in now is landing
  // this very tick, so the first wave sees no gap between the two
  ReleaseHeldFlyIns;
  FTrial.RoomBusy := CannonsScenePlays or (Length(FHeldFlyIns) > 0) or
    FPads.CarouselLanding;
  // A body an event let in holds the gate with the gravels: it waits for
  // the hero to kill it, so the leave at the gate finds no one alive
  var GateHolders := FField.CountAliveOf(GravelMonsterId, FGravelScreen) +
    FField.CountAliveGuests(FGravelScreen);
  // The wave holds the gate too; its cap is counted against its own
  // living alone, so a guest let in during the wave does not hold it back
  var WaveAlive := 0;
  if FWaveMonster <> '' then
    WaveAlive := FField.CountAliveOf(FWaveMonster, FGravelScreen);
  var Cue := FTrial.Tick(GateHolders + WaveAlive, WaveAlive);
  TellPress(FPress.Tick);
  // A gravel fallen into the pit comes down on the hero who dropped it,
  // and so does a body of the wave, should one fall out of the room
  if Cue.ReturnFromPit then
  begin
    var FromPit: TMonster;
    var Back := FField.TryReturnPitStray(GravelMonsterId, FGravelScreen,
      HeroColumn, FromPit);
    if not Back and (FWaveMonster <> '') then
      Back := FField.TryReturnPitStray(FWaveMonster, FGravelScreen, HeroColumn,
        FromPit);
    if Back then
      ArriveAgain(FromPit);
  end;
  // 2008 lets every monster down heading left; the trial's gravels go
  // either way, or they all pile up on the left
  if Cue.SpawnGravel and Cue.Herald then
    LetDownFromSky(GravelMonsterId, alHerald).HeadRandomly
  else if Cue.SpawnGravel then
    LetDownFromSky(GravelMonsterId).HeadRandomly;
  // The mark goes up over the hero; the gravel follows it there, wherever
  // he has gone meanwhile
  if Cue.MarkAimed then
  begin
    FAimedColumn := HeroColumn;
    FArrivals.Add(FAimedColumn * SpriteSize + SpriteSize / 2);
  end;
  if Cue.SpawnAimed then
    FField.SpawnFromSkyOver(GravelMonsterId, FGravelScreen, FAimedColumn).HeadRandomly;
  if Cue.SpawnWave then
    LetDownWave(Cue.Herald);
  if Cue.SpawnMedkit then
    LetDownMedkit;
  // The violet light marks the column a moment before the body shows
  if Cue.SkyFall then
    LetDownFromSky(FSkyMonster);
  if Cue.ActEnded then
  begin
    FField.DepartGuests(FGravelScreen);
    FPress.Shut;
    PayActCleared(Cue.Finished);
  end;
end;

// An act cleared pays by the grade and says so in the headline. A reward
// the points buy comes at once, the act's caption under its own; the
// last act's caption goes under the breakthrough's, and the reward after
// it is read.
procedure TMoonGame.PayActCleared(AFinished: Boolean);
begin
  var Score := FeatScore[FDifficulty];
  Inc(FScore, Score);
  var Caption := Format(Tr(SWaveClearedFmt), [Score]);
  if AFinished then
  begin
    FRouletteHeld := BigMessageTicks;
    CelebrateBreakthrough(Caption);
  end
  else if (FScore >= BonusCost) and (FBonus = bkNone) then
    AwardRandomBonus(Caption)
  else
    FMessages.ShowBig(Caption, BigMessageTicks);
end;

// A feat's points, with its '+N' rising from AX, AY, centred by its width
procedure TMoonGame.PayFeat(AX, AY: Double);
begin
  var Score := FeatScore[FDifficulty];
  Inc(FScore, Score);
  var Reward := '+' + IntToStr(Score);
  FMessages.AddScorePopup(Reward, AX - Length(Reward) * SmallAdvance / 2, AY);
end;

// The trial is won: the breakthrough's caption and ring, the suit off,
// the victory track
procedure TMoonGame.CelebrateBreakthrough(const ANote: string);
begin
  FTrialDone := True;
  FMessages.ShowBig(Tr(SBrokeThrough), BigMessageTicks, ANote);
  // The breakthrough shatter RINGS, unlike the silent level-complete
  // one: Snd_bottle right before the suit comes off, which is a ring of
  // orbs now, not the fan of 2008. The levelmass write before it
  // (391-392) is dropped: physics read the hero's and monsters' own
  // copies of the level string, so the write only split off a copy
  // nobody collided with.
  if FHero.HeroForm <> hfNormal then
    FAudio.Play(BottleSoundFile);
  FHenshin.RemoveForm;
  // The level goes on: no timer of its end, the events of the screen
  // take over at the end of the track. A restart brings back
  // FCurrentMusic, the trial's own track.
  PlayVictoryTrack;
end;

// As a sound, not as music: the music channel is left free for the next
// track to fade in over the end of this one
procedure TMoonGame.PlayVictoryTrack;
begin
  FAudio.StopMusic;
  FVictory := FAudio.PlayTrackHeld(VictoryMusicFile);
  FVictoryLeft := FAudio.SecondsOf(FVictory);
end;

procedure TMoonGame.StopVictoryTrack;
begin
  FAudio.StopHeld(FVictory);
  FVictory.Channel := -1;
  FVictoryLeft := NoVictoryLeft;
end;

// Verbatim ladder of moon.dpr 826-864, quirks included: the 4th bonus
// is 'Неуязвимый' +25 and the 7th is 'Бог войны' +50; every other one
// pays +10 until the end of days. The counter dies with any damage
// (see HurtHero).
procedure TMoonGame.ProcessKillStreak;
const
  StreakGoal = 10;
begin
  Inc(FKillStreak);
  if FKillStreak < StreakGoal then
    Exit;
  FKillStreak := 0;

  Inc(FStreakBonusCount);
  case FStreakBonusCount of
    4: AwardStreakBonus(Tr(SStreakBigInvincible),
         Tr(SStreakSmallInvincible), 25);
    7: AwardStreakBonus(Tr(SStreakBigWarGod), Tr(SStreakSmallWarGod), 50);
  else
    AwardStreakBonus(Tr(SStreakBigTen), Tr(SStreakSmallTen), 10);
  end;
end;

procedure TMoonGame.AwardStreakBonus(const ABig, ASmall: string;
  APoints: Integer);
begin
  FMessages.ShowBig(ABig, BigMessageTicks);
  FMessages.AddTicker(ASmall, TickerStreakTicks);
  Inc(FScore, APoints);
end;

// A trigger's or an event's track: played now and remembered, so a
// restart respawns into it. '' is a no-op. A track handed over after a
// fade-out is remembered at once: a death in the fade restarts into it.
procedure TMoonGame.ChangeMusic(const AFileName: string; AFadeSeconds,
  AFadeOutSeconds: Single);
begin
  if AFileName = '' then
    Exit;
  FCurrentMusic := AFileName;
  if AFadeOutSeconds > 0 then
    FAudio.HandOverMusic(AFileName, mmLoop, AFadeOutSeconds, AFadeSeconds)
  else
    FAudio.PlayMusic(AFileName, mmLoop, AFadeSeconds);
end;

// The one rider a rebuild keeps out of the depth: monsters fall through
function TMoonGame.HeroRides(const APad: TPad): Boolean;
begin
  Result := APad = FHero.DeckUnderFeet;
end;

// A dynamic object hung on a pad or a monster looks it up here every
// tick. Levels.Defs has refused a tag both carry.
// A heeled pad turns what hangs on it about the middle of its picture, as
// a spinning monster turns its own: the picture turns there too
procedure TMoonGame.HeelRigs(const APad: TPad; var AStand: TParentStand);
begin
  AStand.Spins := (APad.HeelAt(0) <> 0) or (APad.HeelAt(1) <> 0);
  if not AStand.Spins then
    Exit;
  var Glide := APad.Glide(0);
  AStand.Spin.Axis.X := APad.Placement.Width / 2;
  AStand.Spin.Axis.Y := APad.PictureHeight / 2;
  AStand.Spin.Pose.Center.X := AStand.X + AStand.Spin.Axis.X;
  AStand.Spin.Pose.Center.Y := AStand.Y + AStand.Spin.Axis.Y;
  AStand.Spin.Pose.Angle := APad.HeelAt(1);
  AStand.Spin.LastPose.Center.X := AStand.Spin.Pose.Center.X + Glide.X;
  AStand.Spin.LastPose.Center.Y := AStand.Spin.Pose.Center.Y + Glide.Y;
  AStand.Spin.LastPose.Angle := APad.HeelAt(0);
end;

function TMoonGame.FlockPadKnocked(const APad: TPad): Boolean;
begin
  for var i := 0 to High(FFlockPads) do
    if FFlockPads[i] = APad then
      Exit(FFlock.Knocked(i));
  Result := False;
end;

function TMoonGame.LocateParent(const ATag: string;
  out AStand: TParentStand): Boolean;
begin
  AStand := Default(TParentStand);
  var FailingLook: Boolean;
  var Pad := FPads.FindWearer(ATag, FailingLook);
  if Pad <> nil then
  begin
    AStand.Screen := Pad.Screen;
    AStand.X := Pad.Left;
    AStand.Y := Round(Pad.Top) + Pad.Lift(1);
    AStand.Glide := Pad.Glide(0);
    // A broken pad puts out its own rigs and lights those of its failing
    // look; a dormant pad has none lit
    AStand.Alive := (Pad.Failed = FailingLook) and not Pad.Dormant;
    // A pad working its jets lifts what hangs on it: flat out in a
    // flight and just before one, in fits when it is a pad that plunges;
    // a shelf lights it to warn that it is about to slide in
    AStand.Effort := Pad.Effort;
    // Into the depth as the picture of a flying pad goes: the same depth
    // at the two ticks, the same shrink and shade, about the same point.
    // A shelf slides in alone: what hangs on it stays in front.
    AStand.Depth.Sunk := Pad.RigDepth(1);
    AStand.Depth.LastSunk := Pad.RigDepth(0);
    AStand.Depth.Shrink := 1 - DeepScale;
    AStand.Depth.Dim := 1 - DeepTone;
    AStand.Depth.Pivot := Pad.Middle;
    // A knocked barge's engine is dead: its lamps and its jet go out
    if FlockPadKnocked(Pad) then
      AStand.Alive := False;
    HeelRigs(Pad, AStand);
    Exit(True);
  end;
  for var Monster in FField.Monsters do
  begin
    if Monster.Tag <> ATag then
      Continue;
    AStand.Screen := Monster.Screen;
    // Where TMonster.Draw puts the sprite: the feet line is Y, lifted by
    // the deck underfoot
    AStand.X := Round(Monster.X);
    AStand.Y := Round(Monster.Y) - SpriteSize + Monster.DeckLift(1);
    // A body flying off the top keeps its jets: they lift it away
    // What hangs on a shell goes out with it, and is lit on the new one
    AStand.Alive := ((Monster.Life = mlAlive) and not Monster.Transforms) or
      Monster.Leaving;
    AStand.Spins := Monster.Disc <> nil;
    if AStand.Spins then
    begin
      AStand.Spin.Pose.Center := Monster.Disc.Pose.Center;
      AStand.Spin.Pose.Angle := Monster.Disc.Pose.Angle;
      AStand.Spin.LastPose.Center := Monster.Disc.LastPose.Center;
      AStand.Spin.LastPose.Angle := Monster.Disc.LastPose.Angle;
      AStand.Spin.Axis.X := SpriteSize / 2;
      AStand.Spin.Axis.Y := SpriteSize / 2;
    end;
    Exit(True);
  end;
  Result := False;
end;

// What a scene acts on this tick: the field is reborn on every restart
function TMoonGame.SceneStage: TSceneStage;
begin
  Result.Hero.X := FHero.X + SpriteSize / 2;
  Result.Hero.Y := FHero.Y - SpriteSize / 2;
  Result.Field := FField;
  Result.Bullets := FMonsterBullets;
end;

// The solid layer debris and sparks ring off: the collision grid of the
// hero's screen and the bodies of its pads, the point in screen units
function TMoonGame.SolidUnderPoint(AX, AY: Single): Boolean;
begin
  Result := FLevel.SolidAtPoint(FHero.Screen, AX, AY) or
    FPads.BodyAt(FHero.Screen, AX, AY);
end;

// The pads of the hero's screen under what falls on them
function TMoonGame.PadFooting: TFooting;
begin
  Result.Carry :=
    function(AX, AFeetY: Single): TSdlFPoint
    begin
      Result := FPads.CarryAt(FHero.Screen, AX, AFeetY);
    end;
  Result.Sway :=
    function(AX, AFeetY, AAlpha: Single): Single
    begin
      Result := FPads.SwayAt(FHero.Screen, AX, AFeetY, AAlpha);
    end;
end;

// bottle.wav is what a barrel dies with: the pops are barrel blasts
procedure TMoonGame.EchoAftershock;
begin
  FAudio.Play(BottleSoundFile);
  FShake.AddTrauma(AftershockTrauma);
end;

// Warm the sound cache at startup so the first shot reads from RAM,
// not from disk. The roster assembles itself: hero one-shots + the
// weapon map + every deathSounds entry of monsters.json - no second
// hand-maintained list to drift out of sync.
procedure TMoonGame.PreloadSounds;
begin
  FAudio.Load(PainSoundFile);
  FAudio.Load(PitSoundFile);
  FAudio.Load(BottleSoundFile); // the ceremony loads its own; the game's blasts
  FAudio.Load(BonusSoundFile);
  FAudio.Load(RageBlastSoundFile);
  FAudio.Load(DiscFallSoundFile);
  FAudio.Load(DiscBlastSoundFile);
  FAudio.Load(DiscEyeSoundFile);
  FAudio.Load(RageWhirlSoundFile);
  FAudio.Load(RageBreakSoundFile);
  FAudio.Load(RageGatherSoundFile);
  FAudio.Load(RageBlazeSoundFile);
  FAudio.Load(BossCrashSoundFile);
  FAudio.Load(PadHumSoundFile);
  FAudio.Load(PadClickSoundFile);
  FAudio.Load(PadClackSoundFile);
  for var Name in ArmorHitSounds do
    FAudio.Load(Name);
  FAudio.Load(RicochetSoundFile);
  FAudio.Load(CannonShotSoundFile);
  FAudio.Load(RamRumbleSoundFile);
  FAudio.Load(RamHissSoundFile);
  FAudio.Load(RamWhineSoundFile);
  FAudio.Load(SweeperBlastSoundFile);
  FAudio.Load(TerminalKeySoundFile);
  FAudio.Load(SphereFormSoundFile);
  FAudio.Load(SphereTakeSoundFile);
  FAudio.Load(HeartbeatSoundFile);
  FAudio.Load(SpinRiseSoundFile);
  FAudio.Load(SpinHoldSoundFile);
  FAudio.Load(ScrapeSoundFile);
  FAudio.Load(WheelLandSoundFile);
  FAudio.Load(JetFireSoundFile);
  FAudio.Load(JetHoverSoundFile);
  FAudio.Load(OrbHitSoundFile);
  FAudio.Load(MagnetHumSoundFile);
  FAudio.Load(MagnetThrowSoundFile);
  FAudio.Load(HoneycombDownSoundFile);
  FAudio.Load(HoneycombUpSoundFile);
  FAudio.Load(HullGroanSoundFile);
  FAudio.Load(HullBreakSoundFile);
  FAudio.Load(FlightDownSoundFile);
  FAudio.Load(BargeDockSoundFile);
  // Decoded whole at the trial's end it would stall the victory a frame
  FAudio.LoadTrack(VictoryMusicFile);
  for var Name in WeaponShotSounds do
    FAudio.Load(Name);
  for var Def in FMonsters.AllDefs do
    for var Name in Def.DeathSounds do
      FAudio.Load(Name);
end;

// ---------------------------------------------------------------------------
// HENSHIN - what the ceremony (Game.Henshin) asks the game for: a point of
// health, a stretch of mercy; the rite and the burst live in
// Game.HeroOrbs. The world does NOT pause, as it did not in 2008: the boss
// keeps shooting through the ceremony, and an orb on its way to the hero
// wounds what it flies into. It stands only for the burst's inhale, two
// ticks.
// ---------------------------------------------------------------------------

// Original cured up to 15; we agreed on a modest 10
procedure TMoonGame.CureHero;
const
  MaxHealth = 10;
begin
  if FHeroHealth < MaxHealth then
    Inc(FHeroHealth);
end;

// The hero is spared for ATicks, as after a hit; a pit asks no mercy, as
// ever. A mercy never cuts a longer one short.
procedure TMoonGame.GrantMercy(ATicks: Integer);
begin
  if ATicks > FHurtCooldown then
    FHurtCooldown := ATicks;
end;

// ---------------------------------------------------------------------------
// BONUSES - the reward roulette of moon.dpr 531-543 / 565-602. Every 50
// points buys one random reward; it sits in the slot (the charge HUD
// shows it) until the right mouse button spends it.
// ---------------------------------------------------------------------------

function BonusDisplayName(AKind: TBonusKind): string;
begin
  case AKind of
    bkHealth: Result := Tr(SBonusHealth);
    bkFireRain: Result := Tr(SBonusFireRain);
    bkAura: Result := Tr(SBonusAura);
    bkExplosion: Result := Tr(SBonusExplosion);
  else
    Result := '';
  end;
end;

// ANote goes under the headline, unless the slot is still to be learned
procedure TMoonGame.AwardRandomBonus(const ANote: string);
begin
  // repeat Random(BonusCount+1) until <>0 of 2008 collapses to this -
  // same uniform pick over the real rewards, without the dice dance
  FBonus := TBonusKind(1 + Random(Ord(High(TBonusKind))));
  // The fanfare fires THRICE (539-541) - the loudest sound in the game,
  // as befits free stuff; kept verbatim
  FAudio.Play(BonusSoundFile);
  FAudio.Play(BonusSoundFile);
  FAudio.Play(BonusSoundFile);
  var Note := ANote;
  if not FBonusLearned then
    Note := Tr(SBonusHudHint);
  FMessages.ShowBig(Format(Tr(SBonusAwardFmt), [BonusDisplayName(FBonus)]),
    BigMessageTicks, Note);
end;

function TMoonGame.HeroCenter: TSdlFPoint;
begin
  Result.X := FHero.X + HeroSize / 2;
  Result.Y := FHero.Y - HeroSize / 2;
end;

// His middle over the column, his feet on the bottom line of the row, and
// not on his way up or down: a jump that crosses the cell is no landing
function TMoonGame.HeroStandsIn(ACol, ARow: Integer): Boolean;
const
  FeetSlack = 1;
begin
  if FHero.Dead or FHero.InAir then
    Exit(False);
  var Middle := FHero.X + HeroSize / 2;
  var OnRow := Abs(FHero.Y - (ARow + 1) * TileSize) < FeetSlack;
  Result := OnRow and (Trunc(Middle / TileSize) = ACol);
end;

// The opaque points of the frame the hero is in, where they stand on the
// screen: the orbs of the rite go into him at these
function TMoonGame.HeroBodyPoints: TBodyPoints;
begin
  var Pose := FHero.Pose;
  var Seeds := FShroudPainter.SeedsOf(Pose.Frame);
  SetLength(Result, Length(Seeds));
  for var i := 0 to High(Seeds) do
  begin
    var SeedX := Seeds[i].X;
    if Pose.Mirrored then
      SeedX := HeroSize - SeedX;
    Result[i].X := Pose.Left + SeedX;
    Result[i].Y := Pose.Top + Seeds[i].Y;
  end;
end;

// The matter an aura is drawn out of: the solid cells of the hero's
// screen and the bodies of its pads
function TMoonGame.MatterAround: TMatter;
begin
  for var Row := 0 to ScreenRows - 1 do
    for var Col := 0 to ScreenCols - 1 do
      Result.Cells[Row, Col] := FLevel.SolidAt(FHero.Screen, Col, Row);
  Result.Bodies := FPads.Bodies(FHero.Screen);
end;

// A function without parameters named alone would be called, not passed:
// the references wrap the probes
function TMoonGame.CreateOrbs: THeroOrbs;
var
  Probes: TOrbProbes;
  Targets: TOrbTargets;
begin
  Probes.Alive :=
    function: Boolean
    begin
      Result := not FHero.Dead;
    end;
  Probes.Center :=
    function: TSdlFPoint
    begin
      Result := HeroCenter;
    end;
  Probes.Body :=
    function: TBodyPoints
    begin
      Result := HeroBodyPoints;
    end;
  Probes.Matter :=
    function: TMatter
    begin
      Result := MatterAround;
    end;
  Targets.PopBullet := PopEnemyBullet;
  Targets.Solid := OrbStruckRam;
  Targets.MonsterAt := DangerousMonsterAt;
  Targets.Wound := WoundByOrb;
  Result := THeroOrbs.Create(Probes, Targets);
end;

procedure TMoonGame.CastAura;
begin
  if not FOrbs.CastAura then
    Exit;
  // The orbs are still on their way out of the matter and the ring is
  // no shield yet: the mercy of a hit covers the wait. A pit asks no
  // mercy, as ever.
  GrantMercy(HurtMercyTicks);
end;

// Paid on use, not on the roll
procedure TMoonGame.SpendBonus;
begin
  FScore := ScoreAfterSpend(FScore);
  FBonus := bkNone;
  FBonusLearned := True;
end;

procedure TMoonGame.ActivateQueuedBonus;
const
  ExplosionFan: TFanShape =
    (Rows: 12; Cols: 22; BaseSpeed: 4; SpeedSpread: 2);
begin
  if not FBonusActivateQueued then
    Exit;
  FBonusActivateQueued := False;
  // Held for the throw, the click is its press
  if FHero.Held then
  begin
    FThrow.Press;
    Exit;
  end;
  // No aura or rain of ice in the moon form's henshin
  if FEclipse.Spares then
    Exit;
  if FBonus = bkNone then
    Exit; // a click with an empty slot buys nothing

  case FBonus of
    bkHealth:
      for var i := 1 to BonusHealthGain do
        CureHero;
    bkFireRain:
      FOrbs.PourRain;
    bkAura:
      CastAura;
    bkExplosion:
      begin
        // The only reward with its own sound (592) - the other three
        // work in silence, verbatim
        FAudio.Play(BottleSoundFile);
        // The fan of 2008, flown as the hero's element: past the moon
        // stone its pellets are dark orbs, which sink into what is soft
        // on the Ram as the orb launcher's do
        var Look := blPlain;
        if FOrbs.Lunar then
          Look := blOrb;
        FHero.Bullets.SpawnFan(FHero.X, FHero.Y, ExplosionFan, Look);
        FShake.AddTrauma(BonusExplosionTrauma);
      end;
  end;
  SpendBonus;
end;

// A player who never learned the right click learns it here: the reward
// he holds is named with its button when it can still save him
procedure TMoonGame.RemindOfBonus;
begin
  if (FBonus = bkNone) or (FHeroHealth > BonusNagHealth) or (FBonusNagTicks > 0) then
    Exit;
  FBonusNagTicks := BonusNagTicks;
  FMessages.ShowBig(Format(Tr(SBonusWaitsFmt), [BonusDisplayName(FBonus)]),
    BigMessageTicks, Tr(SBonusHudHint));
end;

// The wound that would kill him finds a reward in the slot: it is spent
// as a life, and he stands up with what the health reward gives
procedure TMoonGame.SaveByBonus;
begin
  var Spent := BonusDisplayName(FBonus);
  SpendBonus;
  for var i := 1 to BonusHealthGain do
    CureHero;
  GrantMercy(SavedMercyTicks);
  FShroud.Start(ReviveLook);
  FAudio.Play(BonusSoundFile);
  FMessages.ShowBig(Format(Tr(SBonusSavedFmt), [Spent]), BigMessageTicks);
end;

procedure TMoonGame.StartPlaying;
begin
  FState := gsPlaying;
  // '1.Космопорт' - the moonlev.txt splash (moon.dpr 1682, 200 ticks)
  FMessages.ShowBig(FLevel.Title.Current, BigTitleTicks);
  // Project[8] of the .moon manifest played here in 2008 (moon.dpr 1731).
  // Remembered as the restart track until a changeMusic trigger takes over
  FCurrentMusic := FLevel.Music;
  // No track of the level's own: the menu's must not play on over it
  if FCurrentMusic = '' then
    FAudio.StopMusic;
  FAudio.PlayMusic(FCurrentMusic, mmLoop);
  FShroud.Start(EntryLook);
  FireScreenTriggers;
  PinRespawnPoint;
  NoteZoneReached;
end;

// Cell mapping of the 2008 bullet block: the wall grid of the screen,
// 0-based (BelongToX/YSprite[1] of WindowProc)
function BulletCellCol(AX: Double): Integer;
begin
  Result := Trunc(ScreenCols * AX / ScreenWidth); // CellOfX - 1
end;

function BulletCellRow(AY: Double): Integer;
begin
  Result := Trunc(ScreenRows * AY / ScreenHeight) - 1;
end;

function BulletOffScreen(const ABullet: TBullet): Boolean;
begin
  Result := (ABullet.X > ScreenWidth) or (ABullet.X < 0) or
    (ABullet.Y > ScreenHeight + SpriteSize) or
    (ABullet.Y < -ScreenHeight / 2);
end;

// A wall of the grid or a pad that bursts bullets. A bullet's picture
// hangs a sprite above its Y: the point it strikes with is up there.
function TMoonGame.BulletStruckWall(const ABullet: TBullet): Boolean;
begin
  if ABullet.Y <= 0 then
    Exit(False);
  Result := FLevel.SolidAt(FHero.Screen, BulletCellCol(ABullet.X),
    BulletCellRow(ABullet.Y)) or
    FPads.StopsBulletAt(FHero.Screen, ABullet.X, ABullet.Y - SpriteSize);
end;

// The stretch a bullet flew in its last tick, in honest screen units: a
// bullet's picture hangs a sprite above its Y, and the stretch rises with it
function BulletStretch(const ABullet: TBullet): TStretch;
begin
  Result.Start.X := ABullet.Last.X;
  Result.Start.Y := ABullet.Last.Y - SpriteSize;
  Result.Finish.X := ABullet.X;
  Result.Finish.Y := ABullet.Y - SpriteSize;
end;

// Did the bullet meet the monster's body on its way this tick
function BulletInMonsterBox(const ABullet: TBullet;
  const AMonster: TMonster): Boolean;
begin
  var Share: Single;
  Result := StretchEntry(BulletStretch(ABullet), AMonster.HitBox, Share);
end;

// The monster a hero's bullet lands on. Where boxes overlap, a dangerous
// monster takes the bullet before a medkit or a barrel sharing its cell;
// among equals the first in the list keeps it
function TMoonGame.HeroBulletTarget(const ABullet: TBullet): TMonster;
begin
  Result := nil;
  for var Monster in FField.Monsters do
  begin
    if (Monster.Screen <> FHero.Screen) or (Monster.Life <> mlAlive) or
      not BulletInMonsterBox(ABullet, Monster) then
      Continue;
    if Monster.Def.Dangerous then
      Exit(Monster);
    if Result = nil then
      Result := Monster;
  end;
end;

// A shield takes the bullet into its light, bare steel in sparks; the
// cannons lose nothing either way
function TMoonGame.BulletStruckCannon(const ABullet: TBullet): Boolean;
begin
  var Stretch := BulletStretch(ABullet);
  var At: TSdlFPoint;
  var Met := FCannons.Block(Stretch.Start, Stretch.Finish, At);
  Result := Met <> cbNone;
  if not Result then
    Exit;
  ABullet.Status := bsInactive;
  if Met = cbHull then
    LandCannonStrike(At);
end;

// Verbatim port of the hero half of the WindowProc bullet block: a
// Contact bullet intercepts monster bullets mid-air, any bullet bursts
// against a solid wall keeping 1/8 inertia, off-screen means gone.
procedure TMoonGame.ResolveHeroBulletHits;
begin
  for var Own in FHero.Bullets.Bullets do
  begin
    if Own.Status <> bsFlying then
      Continue;

    // Anti-missile: a Contact bullet destroys a monster bullet mid-air
    if Own.Contact then
      for var Enemy in FMonsterBullets.Bullets do
        if (Enemy.Status = bsFlying) and
           (Own.X > Enemy.X - 6) and (Own.X < Enemy.X + 6) and
           (Own.Y > Enemy.Y - 6) and (Own.Y < Enemy.Y + 6) then
        begin
          Enemy.StartBurst;
          Own.StartBurst;
          Break;
        end;

    if Own.Status <> bsFlying then
      Continue;

    if BulletOffScreen(Own) then
      Own.Status := bsInactive
    else if BulletStruckWall(Own) then
      Own.StartBurstSliding;

    if (Own.Status <> bsFlying) or BulletStruckDeadDisc(Own) or
      BulletStruckCannon(Own) or
      BulletStruckRamHunter(Own) or BulletStruckRamBarrels(Own) or
      BulletStruckRamBunker(Own) or BulletStruckRam(Own) then
      Continue;

    // Hit a monster: knockback dx/2; a death that blows up sends its
    // wave out of RewardMonsterKill
    var Target := HeroBulletTarget(Own);
    if Target <> nil then
    begin
      var Knock := Round(Own.DX / 2);
      SpendBullet(Own, Target);
      Target.TakeDamage(Knock, 1, FMonsterBullets);
      if Target.Life = mlDying then
        RewardMonsterKill(Target);
    end;
  end;
end;

// Where a bullet has struck a monster's armor, in honest screen units:
// the point of its last tick's flight where it first met the hitbox
function ArmorStrike(const ABullet: TBullet; const AMonster: TMonster): TStrike;
begin
  var Body := AMonster.HitBox;
  var Stretch := BulletStretch(ABullet);
  var Share: Single;
  StretchEntry(Stretch, Body, Share);
  var Entry := Stretch.PointAt(Share);

  Result := Default(TStrike);
  Result.X := Entry.X;
  Result.Y := Entry.Y;
  Result.SpeedX := ABullet.DX;
  Result.SpeedY := ABullet.DY;
  Result.Rapid := AMonster.HitWithin(RapidHitTicks);

  TraceEntry(Result, Body);
  if AMonster.Disc <> nil then
    FaceFromCenter(Result, AMonster.Disc.Pose.Center);
end;

// A bullet ends on a monster: in its own burst or, on armor, in sparks
// with no burst at all. Called before the damage lands - the armor is
// asked how long ago it was last hit.
procedure TMoonGame.SpendBullet(const ABullet: TBullet;
  const AMonster: TMonster);
begin
  if AMonster.Def.Material <> mtMetal then
  begin
    ABullet.StartBurst;
    Exit;
  end;
  ABullet.Status := bsInactive;
  var ThrewTracer := FImpacts.Land(ArmorStrike(ABullet, AMonster));
  SoundArmorHit(ThrewTracer);
end;

procedure TMoonGame.SoundArmorHit(AThrewTracer: Boolean);
begin
  if AThrewTracer then
  begin
    FAudio.Play(RicochetSoundFile);
    Exit;
  end;
  if FArmorPings.WaitTicks > 0 then
    Exit;
  // Any ping but the last one: in turn they play a tune
  var Others := Length(ArmorHitSounds) - 1;
  var Step := 1 + Trunc(FArmorPings.Dice.NextUnit * Others);
  FArmorPings.Last := (FArmorPings.Last + Step) mod Length(ArmorHitSounds);
  FAudio.Play(ArmorHitSounds[FArmorPings.Last]);
  FArmorPings.WaitTicks := ArmorSoundGapTicks;
end;

// The kill aftermath: score, death ticker, '+N' popup, streak credit,
// the blast of exploders. AMonster has just flipped to dying. Weather pays
// nothing, shot down or burst: the sky is no bonus farm - only its blast
// goes out.
procedure TMoonGame.RewardMonsterKill(const AMonster: TMonster);
begin
  // Paid when the scene has blown it up
  if AMonster.DiesInScene and (AMonster.Life = mlDying) then
  begin
    BeginDiscDeath(AMonster);
    Exit;
  end;
  if not AMonster.Def.Weather then
  begin
    Inc(FScore, AMonster.Def.Score);
    FMessages.AddTicker(AMonster.Def.DeathText.Current,
      TickerDeathTextTicks);
    // '+N' rises from the body top (Y is the feet line, the body
    // is drawn upward from it)
    FMessages.AddScorePopup('+' + IntToStr(AMonster.Def.Score),
      AMonster.X, AMonster.Y - SpriteSize);
    ProcessKillStreak;
  end;
  // From the middle of the body: X is its left edge, Y the feet line
  var Heart: TSdlFPoint;
  Heart.X := AMonster.X + SpriteSize / 2;
  Heart.Y := AMonster.Y - SpriteSize / 2;
  if AMonster.Def.Blast.Enabled then
    FBlasts.Add(TBlast.Create(Heart, AMonster.Def.Blast));
  // As the wave's lives: a shard keeps its worth on every grade
  var ShardLives: Integer := Round(AMonster.Def.Blast.ShardLives *
    DifficultyMonsterLives[FDifficulty]);
  if not AMonster.DiesInScene then
    FExplosions.Detonate(Heart.X, Heart.Y, AMonster.Def.Explosion, ShardLives);
  if AMonster.Def.Category = mcPickup then
    BurstPickup(AMonster, Heart);
end;

// A pickup destroyed by anything but the hero: the same picture, crumbled
// and let fall, and sparks where it stood
procedure TMoonGame.BurstPickup(const AMonster: TMonster; const AHeart: TSdlFPoint);
const
  PickupSparks = 6;
begin
  BeginUptake(PickupBurst, AMonster);

  var Strike := Default(TStrike);
  Strike.X := AHeart.X;
  Strike.Y := AHeart.Y;
  Strike.NormalY := -1;
  Strike.ExtraSparks := PickupSparks;
  FImpacts.Land(Strike);
end;

// The monster half: walls and the void as above, plus the hero's hide -
// the same downward hitbox, guarded by the mercy window
procedure TMoonGame.ResolveMonsterBulletHits;
begin
  for var Enemy in FMonsterBullets.Bullets do
  begin
    if Enemy.Status <> bsFlying then
      Continue;
    if BulletOffScreen(Enemy) then
      Enemy.Status := bsInactive
    else if BulletStruckWall(Enemy) then
      Enemy.StartBurstSliding
    else if (FHurtCooldown = 0) and not FHero.Dead and
      not FLanding.Running and (Enemy.X > FHero.X + 8) and
      (Enemy.X < FHero.X - 8 + SpriteSize) and
      (Enemy.Y > FHero.Y) and (Enemy.Y < FHero.Y + SpriteSize) then
    begin
      Enemy.StartBurst;
      FMessages.AddTicker(Tr(SHitByBullet), TickerNoticeTicks);
      FAudio.Play(PainSoundFile);
      HurtHero;
    end;
  end;
end;

function BoxHolds(const ABox: TSdlFRect; AX, AY: Single): Boolean;
begin
  Result := (AX > ABox.X) and (AX < ABox.X + ABox.W) and
    (AY > ABox.Y) and (AY < ABox.Y + ABox.H);
end;

// The enemy bullet in flight within an orb's reach of the point, nil
// when there is none. A bullet's picture hangs a sprite above its Y:
// the point it is met at is up there.
function TMoonGame.EnemyBulletNear(AX, AY: Single): TBullet;
begin
  for var Enemy in FMonsterBullets.Bullets do
    if (Enemy.Status = bsFlying) and (Abs(Enemy.X - AX) < OrbReach) and
      (Abs(Enemy.Y - SpriteSize - AY) < OrbReach) then
      Exit(Enemy);
  Result := nil;
end;

// An enemy bullet within an orb's reach of the point bursts; False when
// there is none
function TMoonGame.PopEnemyBullet(AX, AY: Single): Boolean;
begin
  var Enemy := EnemyBulletNear(AX, AY);
  if Enemy <> nil then
  begin
    Enemy.StartBurst;
    Exit(True);
  end;
  // A shell of the bunker or a bomb aloft is stopped by the orb as a
  // bullet is; it bursts after the strike, which walks the orbs still
  var At: TSdlFPoint;
  Result := FShells.StopAt(AX, AY, OrbReach, At);
  if Result then
    FStoppedShells := FStoppedShells + [At];
end;

// A shell the orbs stopped bursts where they met it, with all of a burst's
// noise but none of its harm: nobody is wounded and no pad knocked off -
// the ring takes it, a fifth of it nearest the burst going to dust
procedure TMoonGame.BurstStoppedShells;
begin
  for var At in FStoppedShells do
  begin
    FExplosions.Detonate(At.X, At.Y, ekBarrel);
    FAudio.Play(BottleSoundFile);
    FShake.AddTrauma(ShellBurstTrauma);
    FOrbs.Blast(At, AuraShellShare, AuraBurstReach);
  end;
  FStoppedShells := nil;
end;

// An orb's way of this tick meets a part of the Ram that answers it. On
// the road a head's target takes a life, as a bullet's hit does, and the
// stone's charge rises with it; a plate under the sweeper or the bunker's
// honeycomb takes the orb into its light and costs nothing. Aloft the
// magnet and the nozzles take a life of the hull while they are hot. The
// hull's honeycomb, the cold hull and the wheels let an orb through: a
// dark orb passes matter. An orb that has not moved meets what it stands
// in, coming down.
function TMoonGame.OrbStruckRam(const AFrom, ATo: TSdlFPoint): Boolean;
begin
  if FHero.Dead or not FRam.Present then
    Exit(False);
  var From := AFrom;
  if (From.X = ATo.X) and (From.Y = ATo.Y) then
    From.Y := From.Y - 1;
  var At: TSdlFPoint;
  if FRam.StrikeHunter(From, ATo, At) then
  begin
    if FRam.Landed then
    begin
      FStoneTank.Wound(1 / FRam.FullLives);
      FAudio.Play(OrbHitSoundFile);
    end;
    Exit(True);
  end;
  var Guarded: Boolean;
  if FRam.StrikeBarrels(From, ATo, At, Guarded) then
  begin
    if FRam.Landed then
    begin
      FStoneTank.Wound(1 / FRam.FullLives);
      FAudio.Play(OrbHitSoundFile);
    end;
    Exit(True);
  end;
  if FRam.StrikeBunker(From, ATo, At, Guarded) then
  begin
    if FRam.Landed then
    begin
      FStoneTank.Wound(FRam.HitShare);
      FAudio.Play(OrbHitSoundFile);
    end;
    Exit(True);
  end;
  var Normal: TSdlFPoint;
  var Soft := (FRam.Magnet.Soft and FRam.StrikeMagnet(From, ATo, At, Normal)) or
    (FRam.NozzlesSoft and FRam.StrikeNozzles(From, ATo, At, Normal));
  // Only a hot part is asked for a life
  Result := False;
  if Soft then
    Result := WoundHull;
  if Result then
    FAudio.Play(OrbHitSoundFile);
end;

// The dangerous monster of the hero's screen whose body holds the
// point, nil when none does. A medkit, a weapon, a barrel are not
// dangerous: an orb passes through them unspent.
function TMoonGame.DangerousMonsterAt(AX, AY: Single): TMonster;
begin
  for var Monster in FField.Monsters do
    if (Monster.Screen = FHero.Screen) and (Monster.Life = mlAlive) and
      Monster.Def.Dangerous and BoxHolds(Monster.HitBox, AX, AY) then
      Exit(Monster);
  Result := nil;
end;

// What an orb or a ray of the burst costs a monster: a life. Not through
// SpendBullet: armor answers an orb with no sparks and no ping.
procedure TMoonGame.WoundByOrb(const AMonster: TMonster);
begin
  AMonster.TakeDamage(0, 1, FMonsterBullets);
  if AMonster.Life = mlDying then
    RewardMonsterKill(AMonster);
end;

// The hero's body in honest screen units, as a monster's HitBox: the box a
// monster's bullet lands in
function HeroBody(const AHero: THero): TSdlFRect;
begin
  Result.X := AHero.X + HitInset;
  Result.Y := AHero.Y - SpriteSize;
  Result.W := SpriteSize - 2 * HitInset;
  Result.H := SpriteSize;
end;

// What shelters from a blast is what stops a bullet: a wall of the grid
// or a pad that bursts bullets
function TMoonGame.BlastStoppedAt(AX, AY: Single): Boolean;
begin
  Result := FLevel.SolidAtPoint(FHero.Screen, AX, AY) or
    FPads.StopsBulletAt(FHero.Screen, AX, AY);
end;

// A blast is no one's side: an enemy, a barrel, a medkit - whatever
// stands in the wave loses lives. A barrel it kills blows up in its turn.
// A pickup is light: the wave throws it instead of shoving it, and a
// pickup in the air is out of a wave's reach - the next blast of a chain
// neither throws it back nor wears it down.
procedure TMoonGame.StrikeMonsters(const ABlast: TBlast);
begin
  for var Monster in FField.Monsters do
  begin
    if (Monster.Screen <> FHero.Screen) or (Monster.Life <> mlAlive) then
      Continue;
    var IsPickup := Monster.Def.Category = mcPickup;
    if IsPickup and Monster.InFlight then
      Continue;
    var Body := Monster.HitBox;
    var Near := NearestPoint(Body, ABlast.Heart);
    if not ABlast.Strikes(Monster, Near, BlastStoppedAt) then
      Continue;

    var Knock := ABlast.Knock(Near, Body.X + Body.W / 2);
    if IsPickup then
    begin
      Monster.Throw(Round(Knock * PickupThrow));
      Knock := 0;
    end;
    Monster.TakeDamage(Knock,
      ABlast.Lives(Near, DifficultyMonsterLives[FDifficulty]),
      FMonsterBullets);
    if Monster.Life = mlDying then
      RewardMonsterKill(Monster);
  end;
end;

procedure TMoonGame.StrikeHero(const ABlast: TBlast);
begin
  if FHero.Dead or FLanding.Running then
    Exit;
  var Near := NearestPoint(HeroBody(FHero), ABlast.Heart);
  if not ABlast.Strikes(FHero, Near, BlastStoppedAt) then
    Exit;
  // The mercy window holds against a wave as it does against a bullet
  if FHurtCooldown > 0 then
    Exit;
  FMessages.AddTicker(Tr(SHurtByBlast), TickerNoticeTicks);
  FAudio.Play(PainSoundFile);
  HurtHero;
end;

// A blast born while the waves are walked - a barrel one of them has
// killed - goes to the end of the list and waits for the next tick
procedure TMoonGame.ResolveBlasts;
begin
  for var i := FBlasts.Count - 1 downto 0 do
  begin
    var Blast := FBlasts[i];
    Blast.Spread;
    StrikeMonsters(Blast);
    StrikeHero(Blast);
    if Blast.Spent then
      FBlasts.Delete(i);
  end;
end;

// A live shard wounds the body it falls on - an enemy, a barrel, the
// hero - but only below the feet of the body it flew out of: on that
// body's own floor the wave has had its say, and a shard there is
// decoration. A body it kills may blow up and throw shards of its own.
function TMoonGame.ShardStruck(const AShard: TLiveShard): Boolean;
begin
  Result := False;
  if AShard.Drop <= ShardWoundsBelow then
    Exit;
  // An orb takes a shard as it takes a bullet, ahead of whatever it falls on
  if FOrbs.TakesAt(AShard.X, AShard.X, AShard.Y) then
    Exit(True);

  for var Monster in FField.Monsters do
  begin
    if (Monster.Screen <> FHero.Screen) or (Monster.Life <> mlAlive) or
      not BoxHolds(Monster.HitBox, AShard.X, AShard.Y) then
      Continue;
    Monster.TakeDamage(Round(AShard.SpeedX / 2), AShard.Lives,
      FMonsterBullets);
    if Monster.Life = mlDying then
      RewardMonsterKill(Monster);
    Exit(True);
  end;

  if FHero.Dead or not BoxHolds(HeroBody(FHero), AShard.X, AShard.Y) then
    Exit;
  Result := True;
  // The mercy window holds against a shard as it does against a bullet
  if FHurtCooldown > 0 then
    Exit;
  FMessages.AddTicker(Tr(SHurtByBlast), TickerNoticeTicks);
  FAudio.Play(PainSoundFile);
  HurtHero;
end;

procedure TMoonGame.HurtHero;
begin
  if FHero.Dead then
    Exit;
  // From the brake of the henshin on nothing wounds him, nor from the
  // hull's burst on, nor while the disc dies
  if FEclipse.Spares or FLanding.Running or FDiscScene.Spares then
    Exit;
  FKillStreak := 0; // 2008 reset it at every damage site (752/781/985)
  Dec(FHeroHealth);
  GrantMercy(HurtMercyTicks);
  // Only the health reward stands in for a death: any reward would make
  // a hoard of points a stock of lives
  if (FHeroHealth <= 0) and (FBonus = bkHealth) then
  begin
    SaveByBonus;
    Exit;
  end;
  if FHeroHealth <= 0 then
  begin
    FHero.Kill; // the d-frames play; the world keeps moving without him
    FOrbs.Fall;
    FShroud.Clear;
    FUptake.Drop;
    FSphere.Drop;
    FGameOverTimer := GameOverDelayTicks;
    // Dying cancels the pending exit: the door reopens when the reborn
    // hero kills the reborn boss. (2008 raced its GameOver timer against
    // ToEndLev and the menu won - same spirit, cleaner mechanics.)
    FEndLevelTimer := 0;
  end
  else
    RemindOfBonus;
end;

procedure TMoonGame.RestartLevel;
begin
  // Death rewinds to the checkpoint: the respawn point of the CURRENT
  // screen or, without one, its entry point, kept fresh by transitions
  // and heroX/heroY triggers - dying on screen 9 no longer costs the
  // whole level. The world around it
  // restarts in full: monsters and all, barrels regrow, gravels rise
  // again. (2008 had no respawn - death led to the menu; the checkpoint
  // only served the pits. Our auto-restart deviation now reads it too.)
  FField.Free;
  FField := TMonsterField.Create(FRenderer, FMonsters, FLevel, FPads,
    FDifficulty, DifficultyMonsterLives[FDifficulty]);
  WarmPickupPictures;
  WarmDiscDeath;
  // The pads first: Reseat finds the pad of a lamp where the level file
  // puts it
  FPads.Rewind(RollDiceSeed);
  FArena.Reset;
  FDynamics.Reseat;
  FHero.Bullets.Clear;
  FMonsterBullets.Clear;
  FUpheaval.Clear;
  ClearDiscDeath;
  ClearDiscRage;
  FBossBar.Clear;
  FExplosions.Clear;
  FBlasts.Clear;
  FImpacts.Clear;
  FArrivals.Clear;
  FCannons.Clear;
  FRam.Clear;
  FWrecks.Clear;
  FCapsules.Clear;
  FShells.Clear;
  FStoneTank.Clear;
  FHeartbeat.Stop;
  ClearEclipse;
  FEnergyGauge.Dock;
  FBelt.Clear;
  // The road whole again; a restart past the launcher runs it out anew
  ClearPier;
  FFarPlane.Clear;
  FFangs.Clear(RollDiceSeed);
  FDrift.Clear(RollDiceSeed);
  StopRamRumble;
  FOrbs.Rewind;
  FHero.Revive;
  FHero.SetScreenX(FCheckpointX);
  FHero.SetY(FCheckpointY); // drops into a fall: no standing on air
  FUptake.Clear;
  FSphere.Clear;
  FShroud.Clear;
  FShroud.Start(ReviveLook);
  FHeroHealth := DifficultyHeroHealth[FDifficulty];
  if FRam.Entered then
    FHeroHealth := RamRestartHealth;
  if FPastBunker then
    FHeroHealth := PastBunkerHealth;
  FHurtCooldown := 0;
  // See the LoadLevel comment: 2008 never cleared this flag, here it
  // would softlock the reborn screen. The screen trigger of the trial
  // raises it again.
  FTrial.Stop;
  FMedkitBank := '';
  FWaveMonster := '';
  FWaveBank := '';
  FTrialDone := False;
  // What opened the door regrows with the field: the door waits for it
  // again
  FDoorOpened := False;
  FPress.Shut;
  FSkyMonster := '';
  FHeldFlyIns := [];
  FCannonSmoke := 0;
  // Monsters regrow, so the score they paid out is taken back -
  // otherwise dying becomes a farming strategy. Captions die with you.
  FScore := 0;
  FKillStreak := 0;
  FStreakBonusCount := 0;
  FMessages.Clear;
  FGoRight.Hide;
  StopVictoryTrack;
  // A fresh boss means a fresh ceremony (the new TMonster resets its
  // henshin flag too)
  FHenshin.Reset;
  // Score burns on restart (anti-farm), so the unspent reward burns too
  FBonus := bkNone;
  FBonusActivateQueued := False;
  FBonusNagTicks := 0;
  // The boss regrows calm, so his rage track must not outlive him -
  // and win.ogg dies with the cancelled exit. FCurrentMusic covers the
  // screens that have no changeMusic trigger of their own (most of
  // them); a screen that HAS one replays it via the re-arm below. The
  // track that already plays plays on: a death does not start it over.
  if not FAudio.Plays(FCurrentMusic) then
    FAudio.PlayMusic(FCurrentMusic, mmLoop);
  // Death re-enters the screen: its one-shot triggers re-arm and fire
  // again - teleports are idempotent while the level keeps the screen's
  // respawn point on their target, as both levels do,
  // captions re-introduce the place, the gravel trial rises with the
  // barrels. In 2008 once-per-game came for free - doors open one way
  // and death led to the menu; here death stays on the screen, so the
  // reading is once-per-LIFE.
  for var i := 0 to High(FLevel.Entities) do
    if FLevel.Entities[i].Screen = FHero.Screen then
      FTriggerFired[i] := False;
  for var i := 0 to High(FLevel.ScreenTriggers) do
    if FLevel.ScreenTriggers[i].Screen = FHero.Screen then
      FTriggerFired[Length(FLevel.Entities) + i] := False;
  FDirector.ReArm(FHero.Screen);
  FScenes.ReArm(FHero.Screen, SceneStage);
  FireScreenTriggers;
  // The triggers have just written the checkpoint again
  PinRespawnPoint;
  if FPastLauncher then
  begin
    // The Ram's cue comes with the screen's triggers on the next tick: the
    // barge goes to its station now, or he is put where it is not
    SeatBarge;
    PinPierCheckpoint;
    PlaceAtCheckpoint;
  end
  else if FPastBunker then
  begin
    FCheckpointX := PastBunkerHeroX;
    FHero.SetScreenX(FCheckpointX);
  end;
end;

// What the hero touches is his this tick; what is seen of it from here on
// is the uptake's
procedure TMoonGame.TakeLoot(const AMonster: TMonster);
begin
  var Look := MedkitUptake;
  if AMonster.Def.PickupEffect.Kind = peGiveWeapon then
    Look := WeaponUptake;
  BeginUptake(Look, AMonster);
  AMonster.Collect;
end;

procedure TMoonGame.BeginUptake(const ALook: TUptakeLook; const AMonster: TMonster);
begin
  var Picture := FUptakePainter.PictureOf(AMonster);
  var Box := AMonster.PictureBox;
  FUptake.Start(ALook, Picture, FUptakePainter.ShapeOf(Picture),
    Box.X, Box.Y, AMonster.Mirrored, HeroCenter);
end;

// Built now, so that the first touch does not stop on loading a picture
procedure TMoonGame.WarmPickupPictures;
begin
  for var Monster in FField.Monsters do
    if Monster.Def.Category = mcPickup then
      FUptakePainter.PictureOf(Monster);
end;

procedure TMoonGame.ResolveMonsterContact;
begin
  // Verbatim guard of 2008 ('if not MyHero.death'): the dead are
  // beyond contact - no shoves, no pickups, no desecration.
  if FHero.Dead then
    Exit;

  for var Monster in FField.Monsters do
  begin
    if Monster.Screen <> FHero.Screen then
      Continue;
    if Monster.Life <> mlAlive then
      Continue;
    // A shell in pieces rams nobody
    if Monster.Transforms then
      Continue;

    // Verbatim 2008 box: bounds trimmed on both sides, Y DOWNWARD
    // from both feet lines - the third victim of the same Y-sign trap
    var Touching :=
      (FHero.X + 8 < Monster.X + SpriteSize - 8) and
      (FHero.X + SpriteSize - 8 > Monster.X + 8) and
      (FHero.Y < Monster.Y + SpriteSize) and
      (FHero.Y + SpriteSize > Monster.Y);
    if not Touching then
      Continue;

    // Weather that comes down on the hero bursts on him
    if Monster.Def.Weather then
    begin
      Monster.Burst(FMonsterBullets);
      Continue;
    end;

    case Monster.Def.Category of
      mcPickup:
        begin
          // 'Аптечка активирована' and friends - pickups score nothing
          FMessages.AddTicker(Monster.Def.DeathText.Current,
            TickerDeathTextTicks);
          case Monster.Def.PickupEffect.Kind of
            peHeal:
              CureHero;
            peGiveWeapon:
              TakeWeapon(Monster.Def.PickupEffect);
          end;
          TakeLoot(Monster);
        end;
    else
      if Monster.Def.Dangerous then
      begin
        Monster.NoteHeroContact;
        if FHurtCooldown = 0 then
        begin
          FMessages.AddTicker(Tr(SHurtByMonster), TickerNoticeTicks);
          FAudio.Play(PainSoundFile);
          HurtHero;
        end;
        // 'Монстряк слегка толкает героя' - a 4-unit shove away.
        // Through ShoveX, not a raw X write: 2008 wrote the position
        // directly and a monster could grind the hero into a wall
        if FHero.X > Monster.X then
          FHero.ShoveX(4)
        else
          FHero.ShoveX(-4);
      end;
    end;
  end;
end;

// The sphere forms with its middle on the middle of the cell
procedure TMoonGame.FormSphere(ACol, ARow: Integer; ASize: Single);
begin
  FSphere.Form(FHero.Screen, (ACol - 0.5) * TileSize, (ARow - 0.5) * TileSize,
    ASize);
  FAudio.Play(SphereFormSoundFile);
end;

// The burst and the first pip are in the tick of the touch; the rest of
// the pips follow the sphere's clock
procedure TMoonGame.ResolveSphereContact;
begin
  if FHero.Dead or not FSphere.Touches(HeroBody(FHero), FHero.Screen) then
    Exit;
  FSphere.Take;
  FAudio.Play(SphereTakeSoundFile);
end;

procedure TMoonGame.GiveSpherePip;
begin
  if FSphere.PipDue and (FHeroHealth < SphereHealth) then
    Inc(FHeroHealth);
end;

// Through a door the pips still due are his at once, as the light is
procedure TMoonGame.SettleSphere;
begin
  if FSphere.Filling then
    FHeroHealth := SphereHealth;
  FSphere.Settle;
end;

// A cannon is no bunker: its body wounds, and shoves the hero off the wall
// it hangs on
procedure TMoonGame.ResolveCannonContact;
const
  CannonShove = 4;
begin
  if FHero.Dead then
    Exit;
  var Side: TCannonSide;
  if not FCannons.Touches(HeroBody(FHero), Side) then
    Exit;
  if FHurtCooldown = 0 then
  begin
    FMessages.AddTicker(Tr(SHurtByMonster), TickerNoticeTicks);
    FAudio.Play(PainSoundFile);
    HurtHero;
  end;
  if Side = csLeft then
    FHero.ShoveX(CannonShove)
  else
    FHero.ShoveX(-CannonShove);
end;

// ---------------------------------------------------------------------------
// THE RAM - TEK-R13 of the boss arena; the rules are Game.Ram's
// ---------------------------------------------------------------------------

// The whole entrance begins in silence: the track before it fades out and
// is no longer the one a restart brings back
procedure TMoonGame.StartRam(const AOrders: TRamOrders);
begin
  FRamMedkitPads := AOrders.MedkitPads;
  FRamTitle := AOrders.Title;
  if FPastLauncher then
  begin
    ResumeAboard(AOrders);
    Exit;
  end;
  if FPastBunker then
  begin
    ResumePastBunker(AOrders);
    Exit;
  end;
  if not FRam.Start(AOrders, DifficultyMonsterLives[FDifficulty]) then
    Exit;
  FCurrentMusic := '';
  FAudio.FadeOutMusic(AOrders.SilenceSeconds);
end;

// Right before the henshin, where a death past the bunker comes back and
// the End key's last step goes: the hull turning round beyond the left
// edge, its mast empty; the road coming up to speed under the city's
// emblem; the screen's own pads gone, as the sweeper's wave took them; the
// charge at the bunker's ceiling, its last percents to come
procedure TMoonGame.ResumePastBunker(const AOrders: TRamOrders);
begin
  FRam.StartPastBunker(AOrders);
  for var Pad in FPads.Standing(FHero.Screen) do
    Pad.Doze;
  FFarPlane.RideToEmblem;
  FDrift.BeginAfterWave;
  FBelt.Start;
  FStoneTank.BeginPastTheHeads;
  FOrbs.Charge(FStoneTank.Ceiling - FOrbs.Energy);
  FEnergyGauge.Lift;
  StopRamRumble;
  FRamRumble := FAudio.PlayLooped(RamRumbleSoundFile);
  if not FAudio.Plays(AOrders.Track) then
    ChangeMusic(AOrders.Track);
end;

// Point B - aboard the barge, where a death past the launcher comes back
// and the End key's fourth step goes: the honeycomb and the wheels gone,
// the hull hanging over the barge at its station; the orb launcher in his
// hands, the hull's lives and their bar; the road gone, the belt at the
// flight's pace; the screen's own pads gone; the charge full and the
// eclipse struck, so none of the henshin plays again
procedure TMoonGame.ResumeAboard(const AOrders: TRamOrders);
begin
  var StationMiddle: Single := StationLeft + BargeLength / 2;
  FRam.StartHanging(AOrders, StationMiddle);
  for var Pad in FPads.Standing(FHero.Screen) do
    Pad.Doze;
  FFarPlane.RideToEmblem;
  FDrift.Cease;
  FBelt.Run(BeltFlight);
  FStoneTank.BeginPastTheHeads;
  FOrbs.Charge(FullEnergy - FOrbs.Energy);
  FEclipse.Start;
  FEclipse.Strike;
  FEclipse.StopSparing;
  FHero.HeroForm := hfMoon;
  GiveOrbLauncher;
  FLevel.EraseRow(FHero.Screen, RoadRow);
  SeatBarge;
  StopRamRumble;
  FRamRumble := FAudio.PlayLooped(JetHoverSoundFile);
  if not FAudio.Plays(FRam.FlightTrack) then
    ChangeMusic(FRam.FlightTrack);
end;

// The barge at its station on its line, its pad awake there
procedure TMoonGame.SeatBarge;
begin
  FBarge.Station;
  if FBargePad = nil then
    Exit;
  FBargePad.Wake;
  FBargePad.FlyTo(FBarge.Left, RamFloorY, 0);
end;

// The orb launcher in his hands as the take puts it there: the gun he
// holds put away, the launcher his, the hull's lives armed and their bar
// coming down - past point C with the lives of its door
procedure TMoonGame.GiveOrbLauncher;
begin
  var Gun := FMonsters.Find(OrbLauncherPickupId).PickupEffect;
  FHero.StowGun;
  FHero.ApplyWeaponPickup(Gun.WeaponType, Gun.FireCooldown, Gun.BulletSpeed,
    Gun.BulletGravity);
  FOrbLauncher.Grant;
  FHullLives.Arm(HullLivesShare[FDifficulty]);
  if FPastAirDoor then
    FHullLives.Resume(AirDoorLives(FHullLives.FullLives));
end;

// The orb launcher taken: the chase goes on. The world moves off again;
// the road runs out - its end, a cliff, comes in from beyond the right
// edge with the world, the grid's row is air and the pier's pad stands in
// for the road, under the tiles as the belt drew them; no more pads are
// sent; the barge hangs a hop past the cliff. A death from now on comes
// back aboard (point B)
procedure TMoonGame.BeginPier;
begin
  // A level with the launcher but no pier and no barge keeps its road
  if (FRoadPad = nil) or (FBargePad = nil) then
    Exit;
  FPastLauncher := True;
  NoteZoneReached;
  FBelt.Start;
  FDrift.Cease;
  // The tiles as the belt drew them: wrapped round the screen, so the
  // first stands a tile short of where the wrap left off
  var Phase := FMod(BeltX(0, FBelt.Travel, ScreenWidth), Double(TileSize));
  FRoad.Start(Phase);
  FLevel.EraseRow(FHero.Screen, RoadRow);
  FRoadPad.Wake;
  FRoadPad.FlyTo(FRoad.PierLeft, RamFloorY, 0);
  FBarge.Moor(FRoad.PierRight);
  FBargePad.Wake;
  FBargePad.FlyTo(FBarge.Left, RamFloorY, 0);
end;

// The whole road again, of the grid; the pads of the air phase back to
// the level file's by the pads' own rewind, the small barges grounded,
// the magnet's catch let go
procedure TMoonGame.ClearPier;
begin
  FRoad.Clear;
  FBarge.Clear;
  FFlock.Clear(RollDiceSeed);
  FBargeFire.Clear;
  for var Pad in FFlockPads do
    Pad.Doze;
  for var i := 0 to High(FFlockMedkits) do
    DropFlockMedkit(i);
  FFlockArrivals := 0;
  ClearMagnet;
  FLevel.RestoreRows;
  FLanding.Clear;
  FGate.Clear;
  FTitles.Clear;
  FWreckage.Clear;
  FWreckFire.Clear;
  FLandingCarries := False;
end;

// The wrecks are cleared with the Ram's, the magnet itself with the Ram
procedure TMoonGame.ClearMagnet;
begin
  FMagnetPad := nil;
  FMagnetWay := Default(TSdlFPoint);
  FMagnetWreck := -1;
  FMagnetStruckHero := False;
  FAudio.StopHeld(FMagnetHum);
  FMagnetHum.Channel := -1;
  FPieces.Clear;
end;

// The pool of the small barges: the pads tagged s13-flock-1, -2 and on, as
// many as the level file has in a row; none on a level without the air
// fight
procedure TMoonGame.BuildFlock;
begin
  FFlockPads := [];
  var Widths: TArray<Double> := [];
  var Pad := FPads.FindTagged(Format(FlockPadTagPattern, [1]));
  while Pad <> nil do
  begin
    FFlockPads := FFlockPads + [Pad];
    Widths := Widths + [Double(Pad.Placement.Width)];
    Pad := FPads.FindTagged(Format(FlockPadTagPattern, [Length(FFlockPads) + 1]));
  end;
  FFlock.Free;
  FFlock := TBargeFlock.Create(Widths, RollDiceSeed);
  FBargeFire.Free;
  FBargeFire := TBargeFire.Create(Length(FFlockPads));
  FFlockMedkits := nil;
  SetLength(FFlockMedkits, Length(FFlockPads));
  FFlockArrivals := 0;
end;

// The small barges, from the moment the barge drifts - the fight on: each
// pad of the pool where the flock flies it, woken as it comes in, put to
// sleep once it is gone; the one the magnet has taken goes the way the
// magnet took it. The barge's deck is where the pier left it and as far
// down as its drift has taken it.
procedure TMoonGame.TickFlock;
var
  Main: TMainBarge;
begin
  if FBarge.Stage = bsDrift then
    FFlock.Start(FlockCounts[FRam.AirTier]);
  FFlock.Grow(FlockCounts[FRam.AirTier]);
  Main.Left := FBarge.Left;
  Main.Top := RamFloorY + FBarge.Dip;
  Main.Width := BargeLength;
  FFlock.Tick(Main);
  for var i := 0 to High(FFlockPads) do
  begin
    var Pad := FFlockPads[i];
    if FFlock.Taken(i) then
    begin
      Pad.Carry(FMagnetWay.X, FMagnetWay.Y);
      Continue;
    end;
    if not FFlock.Flying(i) then
    begin
      if not Pad.Dormant then
        Pad.Doze;
      DropFlockMedkit(i);
      Continue;
    end;
    if Pad.Dormant then
    begin
      Pad.Wake;
      Pad.FlyTo(FFlock.Left(i), FFlock.Top(i), 0);
      Inc(FFlockArrivals);
      if FFlockArrivals mod FlockMedkitEvery = 0 then
        FFlockMedkits[i] := fmDue;
      Continue;
    end;
    Pad.Carry(FFlock.WayX(i), FFlock.WayY(i));
    Pad.Heel(FFlock.Heel(i));
    TickFlockMedkit(i);
  end;
  FMagnetWay := Default(TSdlFPoint);
end;

// A medkit due stands on the middle of its barge's deck once the barge is
// wholly on the screen: off it, the field's walls would hold it back as the
// deck slides out from under it. From then on the deck carries it, and the
// belt takes it out past the left edge with its barge.
procedure TMoonGame.TickFlockMedkit(AIndex: Integer);
begin
  if FFlockMedkits[AIndex] <> fmDue then
    Exit;
  var Left: Double := FFlock.Left(AIndex);
  var Width: Double := FFlock.Width(AIndex);
  if Left + Width > ScreenWidth then
    Exit;
  FField.SpawnStanding(MedkitMonsterId, '', FHero.Screen,
    Left + Width / 2 - SpriteSize / 2, FFlock.Top(AIndex),
    Format(FlockMedkitTagPattern, [AIndex + 1]), False);
  FFlockMedkits[AIndex] := fmAboard;
end;

// A barge gone, seized or grounded takes its medkit with it, if he has
// not taken it first
procedure TMoonGame.DropFlockMedkit(AIndex: Integer);
begin
  if FFlockMedkits[AIndex] = fmAboard then
    FField.RemoveTagged(Format(FlockMedkitTagPattern, [AIndex + 1]));
  FFlockMedkits[AIndex] := fmNone;
end;

// The pier's pad is as long as the pier and rides with it; gone once the
// pier has passed the left edge
procedure TMoonGame.DozeSpentPier;
begin
  if not FRoad.PierStands and not FRoadPad.Dormant then
    FRoadPad.Doze;
end;

function TMoonGame.HeroStandsOn(const APad: TPad): Boolean;
begin
  Result := (APad <> nil) and not FHero.Dead and not FHero.InAir and
    (FHero.DeckUnderFeet = APad);
end;

function TMoonGame.HullSpent: Single;
begin
  if FHullLives.FullLives = 0 then
    Exit(0);
  Result := 1 - FHullLives.Lives / FHullLives.FullLives;
end;

function TMoonGame.HeroAboard: Boolean;
begin
  Result := HeroStandsOn(FBargePad);
end;

// The main barge and the road over the crater: under either is the
// abyss, so the key down does not drop him through them
function TMoonGame.HeroOnTheHarbour: Boolean;
begin
  Result := HeroAboard or HeroStandsOn(FRoadPad);
end;

// The end of the flight: docked, the barge rides the world with the road;
// berthed or on its way there, it docks the tick the road's edge comes
// against its right side
procedure TMoonGame.DockBarge(AWay: Double);
begin
  FBarge.Ride(AWay);
  var Waits := FBarge.Stage in [bsBerthing, bsBerthed];
  if not Waits or not FRoad.PierStands then
    Exit;
  if FRoad.PierLeft > FBarge.Left + BargeLength then
    Exit;
  FBarge.Dock(FRoad.PierLeft - BargeLength);
  FAudio.Play(BargeDockSoundFile);
  FBarge.Rock(BargeDockDepth);
  FShake.AddTrauma(BargeDockTrauma);
end;

// Before the pads' tick, which carries their riders: the pier and its pad
// ride the belt, the barge goes its own way, and the small barges theirs.
// The hero aboard, the belt runs up to the flight's pace; aboard at the
// station, the Ram's magnet is told to come out - the fight
procedure TMoonGame.TickPier(AWay: Double);
begin
  if not FPastLauncher or (FRoadPad = nil) or (FBargePad = nil) then
    Exit;
  FRoad.Tick(AWay);
  FRoadPad.Carry(AWay);
  DozeSpentPier;
  var Boarded := FBarge.Tick(FRoad.PierRight, FRoad.PierStands, HeroAboard);
  if FLanding.Running then
    DockBarge(AWay);
  FBargePad.Carry(FBarge.Way, FBarge.WayDown);
  if Boarded then
    FBelt.Run(BeltFlight);
  if (FBarge.Stage = bsStation) and HeroAboard then
    FRam.DeployMagnet;
  TickFlock;
  TickBargeFire(AWay);
  PinPierCheckpoint;
end;

// A knocked barge burns where the shell struck its deck, on the listing
// picture; the flight's wind takes the smoke back
procedure TMoonGame.TickBargeFire(AWind: Double);
var
  Wounds: TArray<TBargeWound>;
begin
  SetLength(Wounds, Length(FFlockPads));
  for var i := 0 to High(FFlockPads) do
  begin
    Wounds[i].Burning := FFlock.Knocked(i);
    if not Wounds[i].Burning then
      Continue;
    var Pad := FFlockPads[i];
    var Middle: Double := FFlock.Left(i) + FFlock.Width(i) / 2;
    var Across := Middle + FFlock.HitAcross(i);
    Wounds[i].At.X := Across;
    Wounds[i].At.Y := FFlock.Top(i) +
      Pad.HeelLift(Pad.Left + Pad.Placement.Width / 2 + FFlock.HitAcross(i), 1);
  end;
  FBargeFire.Tick(Wounds, AWind * BargeSmokeWindShare);
end;

// Where a pit or a death brings him back past the launcher: onto the
// barge, wherever it is - onto the pier's last tile on the screen while
// the barge is still beyond the right edge; a little over the deck, so he
// drops onto it
procedure TMoonGame.PinPierCheckpoint;
begin
  if FBargePad = nil then
    Exit;
  var Middle: Double := FBargePad.Left + BargeLength / 2;
  var BargeAway := Middle > ScreenWidth - HeroSize / 2;
  if BargeAway and FRoad.PierStands then
    Middle := Min(FRoad.PierRight, Double(ScreenWidth)) - TileSize / 2;
  FCheckpointX := EnsureRange(Middle - HeroSize / 2, 0, ScreenWidth - HeroSize);
  FCheckpointY := RamFloorY + FBarge.Dip - CheckpointDrop;
end;

procedure TMoonGame.PlaceAtCheckpoint;
begin
  FHero.SetScreenX(FCheckpointX);
  FHero.SetY(FCheckpointY);
end;

// Past the bunker, from the heartbeat's charge on: its tempo rises with the
// last percents, then with the ring of the rite, to the burst's last beat;
// from its strike the heart is the monitor's own again, till the throw
// catches the hero and it beats anew with the spin of the pads. The
// monitor hears a beat a tick late - it has ticked already
procedure TMoonGame.TickHeartbeat;
begin
  var Energy := FOrbs.Energy;
  if FThrow.Beats then
    FHeartbeat.Tick(SpinTempo(FThrow.Spin))
  else if FEclipse.Struck then
    FHeartbeat.Stop
  else if FEclipse.Running then
    FHeartbeat.Tick(RiteTempo(RingProgress.Share))
  else if FPastBunker and (Energy >= HeartbeatCharge) then
    FHeartbeat.Tick(ChargeTempo(Energy))
  else
    FHeartbeat.Stop;
  FVitals.Paced := FHeartbeat.Running;
  if not FHeartbeat.Struck then
    Exit;
  FAudio.Play(HeartbeatSoundFile);
  // The last beat twice at once: louder
  if FHeartbeat.Final then
    FAudio.Play(HeartbeatSoundFile);
  FVitals.Beat;
end;

// The charge full past the bunker, the world stops for the henshin - once
// the Ram is whole on the screen, its eye to burn through the dark. The
// rite of the eclipse ticks after the hero has moved this tick: its ring
// keeps to him without trailing a tick behind.
procedure TMoonGame.TickEclipse;
begin
  if FEclipse.Running then
    StepEclipse
  else if FPastBunker and not FHero.Dead and (FOrbs.Energy >= FullEnergy) and
    FRam.CanBrake then
    BeginEclipse;

  var Beat: TRiteBeat;
  Beat.Struck := FHeartbeat.Struck;
  Beat.Pulse := FHeartbeat.Pulse(0);
  FOrbs.TickMoonRite(Beat);
end;

// The scene reads the ring as the rite left it a tick ago
procedure TMoonGame.StepEclipse;
begin
  var Cue := FEclipse.Tick(RingProgress);
  if Cue.Called then
    FHenshin.StartEclipse;
  if Cue.FirstSeat then
    FAudio.PauseMusic(RiteFadeSeconds);
  if Cue.DrawIn then
    FOrbs.MoonRite.DrawIn;
end;

// Its orbs off the matter about him and, on the screen of the chase, out
// of the far city
procedure TMoonGame.BeginMoonRite;
begin
  var Deep: TArray<TSdlFPoint> := [];
  if FHero.Screen = FLevel.FarPlane.Screen then
    Deep := FLevel.FarPlane.CityPoints(FFarPlane.Offsets);
  FOrbs.BeginMoonRite(EclipseMatter, Deep);
end;

// The orbs gone into him, the heart's last beat, then the inhale's
// silence
procedure TMoonGame.BurstEclipse;
begin
  FOrbs.BurstEclipse;
  FHeartbeat.StrikeLast;
end;

// The middle of a pad's picture on the screen
function PadMiddle(const APad: TPad): TSdlFPoint;
begin
  Result := APad.Middle;
  Result.X := Result.X + APad.Left;
  Result.Y := Result.Y + APad.Top;
end;

// The middle of the beam of its deck, which a held pad turns about
function PadPivot(const APad: TPad): TSdlFPoint;
begin
  Result.X := APad.Left + APad.Placement.Width / 2;
  Result.Y := APad.Top + PadBeamDepth / 2;
end;

function SquaredApart(const AFrom, ATo: TSdlFPoint): Single;
begin
  Result := Sqr(ATo.X - AFrom.X) + Sqr(ATo.Y - AFrom.Y);
end;

// APads, the nearest to AFrom first
function NearestFirst(const APads: TArray<TPad>;
  const AFrom: TSdlFPoint): TArray<TPad>;
begin
  Result := Copy(APads);
  for var i := 1 to High(Result) do
  begin
    var Pad := Result[i];
    var Apart := SquaredApart(AFrom, PadMiddle(Pad));
    var Slot := i;
    while (Slot > 0) and (SquaredApart(AFrom, PadMiddle(Result[Slot - 1])) > Apart) do
    begin
      Result[Slot] := Result[Slot - 1];
      Dec(Slot);
    end;
    Result[Slot] := Pad;
  end;
end;

// The hull where it drives off to for the throw, and the middle of it -
// the middle of the arc of the pads
function RamPlaceBox: TSdlFRect;
begin
  Result.X := RamPlaceLeft;
  Result.Y := RamTop;
  Result.W := RamWidth;
  Result.H := RamHeight;
end;

function ArcMiddle: TSdlFPoint;
begin
  Result.X := RamPlaceLeft + RamWidth / 2;
  Result.Y := RamTop + RamHeight / 2;
end;

// The light is back at once; the Ram is thrown away from the hero, where
// the burst came out of him, and drives off to its place; the throw
// begins
procedure TMoonGame.TearDark;
begin
  FEclipse.Strike;
  FRam.Stun(HeroCenter);
  FRam.Withdraw(RamPlaceBox.X);
  FThrow.Start;
end;

// After the burst: he is caught and carried aside, the orbs grip the pads,
// the pads glide round the Ram and spin up on the heart, its lights in
// alarm; the press, and they fly at the honeycomb; the honeycomb down,
// the front wheel breaks off and he is let go; the wheel gone, the Ram
// takes off. What flew last tick meets it first: the wrecks move with the
// Ram, later in the tick.
procedure TMoonGame.TickThrow;
begin
  if not FThrow.Running then
    Exit;
  StrikeHoneycomb;
  if FRam.Shield.State = sdDown then
    FThrow.HoneycombDown;
  if FRam.WheelShed and not FRam.Wheel.Running then
    FThrow.WheelGone;
  var Cue := FThrow.Tick;
  if Cue.Catch then
    CatchHero;
  if Cue.Grip then
    SendOrbs;
  if Cue.SpinUp then
    FAudio.Play(SpinRiseSoundFile);
  if Cue.SpunUp then
    FSpinHum := FAudio.PlayLooped(SpinHoldSoundFile);
  if Cue.Volley then
    BeginVolley;
  for var Number in Cue.LetGo do
    HurlPad(Number);
  if Cue.Shed then
    ShedWheel;
  if Cue.TakeOff then
    FRam.TakeOff;
  if FThrow.Holds then
  begin
    var Hangs := FThrow.HeroAt;
    FHero.HoldAt(Hangs.X, Hangs.Y);
  end;

  var Pulse := FHeartbeat.Pulse(0);
  FWrecks.HeldSpin := FThrow.SpinRate(Pulse);
  FRam.LightsAlarm(FThrow.Spin);
  for var Number in FOrbs.TickGrip(GripBeams, Pulse) do
    SeizePad(Number);
end;

// The hull hangs: a breath, then the orb launcher appears in the middle of the
// screen under the shroud of the respawn, and lies on the road once put
// together. The bar of the hull's lives comes up with the terminal's key
// once he has taken it
procedure TMoonGame.TickOrbLauncher;
begin
  if not FHero.Dead and FRam.Flight.Aloft then
    FOrbLauncher.Start;
  FOrbLauncherShroud.Tick(OrbLauncherPose, FOrbLauncherShroudPainter.SeedsOf(1));
  var Cue := FOrbLauncher.Tick(FOrbLauncherShroud.Assembling);
  if Cue.Appear then
  begin
    FOrbLauncherLeft := OrbLauncherSpotX(HeroCenter.X) - SpriteSize / 2;
    FOrbLauncherShroud.Start(ReviveLook);
  end;
  if Cue.Lay then
    LayOrbLauncher;
  if FHullLives.Tick(FRam.HotAloft) then
    FAudio.Play(TerminalKeySoundFile);
end;

// A pickup like any from now on, standing where its shroud put it
// together; its picture made now, so that the touch does not stop on it
procedure TMoonGame.LayOrbLauncher;
begin
  var Gun := FField.SpawnStanding(OrbLauncherPickupId, OrbLauncherSetName, FHero.Screen,
    FOrbLauncherLeft, RamFloorY, '', False);
  FUptakePainter.PictureOf(Gun);
end;

// The cell of the gun on the road, as a hero's pose: its one frame
function TMoonGame.OrbLauncherPose: THeroPose;
begin
  Result.Frame := 1;
  Result.Texture := FOrbLauncherLying;
  Result.Left := Round(FOrbLauncherLeft);
  Result.Top := Round(RamFloorY) - SpriteSize;
  Result.Mirrored := False;
end;

// The orb launcher puts away the gun he holds, and as he takes it the fight
// with the bare hull begins
procedure TMoonGame.TakeWeapon(const AEffect: TPickupEffectDef);
begin
  var IsOrbLauncher := AEffect.WeaponType = OrbLauncherWeapon;
  if IsOrbLauncher then
    FHero.StowGun;
  FHero.ApplyWeaponPickup(AEffect.WeaponType, AEffect.FireCooldown,
    AEffect.BulletSpeed, AEffect.BulletGravity);
  if not IsOrbLauncher then
    Exit;
  FOrbLauncher.Take;
  FHullLives.Arm(HullLivesShare[FDifficulty]);
  BeginPier;
end;

// The controls are not his from now on: the orbs carry him out of the
// picture, a little over the road by the right edge
procedure TMoonGame.CatchHero;
begin
  FHero.Hold;
  var From: TSdlFPoint;
  From.X := FHero.X;
  From.Y := FHero.Y;
  var Place: TSdlFPoint;
  Place.X := ScreenWidth - HeroPlaceEdge - HeroSize;
  Place.Y := RamFloorY - HeroHover;
  var Path := PlanHoist(From, Place);
  FThrow.Carry(Path);
  CallMissingPads(Path);
end;

// Too few pads in sight for the throw: the rest come in from the pool of
// the chase, from beyond the nearer edge, in by the time he is in his
// place
procedure TMoonGame.CallMissingPads(const APath: THoistPath);
begin
  var InSight := PadsInSight;
  var Missing := ThrowLeastPads - Length(InSight);
  if Missing <= 0 then
    Exit;
  var HeroThere: TSdlFRect;
  HeroThere.X := APath.Place.X;
  HeroThere.Y := APath.Place.Y - HeroSize;
  HeroThere.W := HeroSize;
  HeroThere.H := HeroSize;
  var Taken: TArray<TSdlFRect> := [RamPlaceBox, HeroThere];
  for var Pad in InSight do
    Taken := Taken + [Pad.Body];
  for var Called in PlaceCalledPads(Taken, Missing) do
  begin
    var Pad := FPads.FreeDrifter(FHero.Screen, Called.Width);
    if Pad = nil then
      Pad := FPads.FreeDrifter(FHero.Screen, StepWidth);
    if Pad = nil then
      Exit;
    Pad.SetAdriftComing(Called.Left, Called.Deck, Called.From, APath.Ticks);
  end;
end;

// He is in his place: the orbs go out to the pads in sight, the nearest
// first, as many as the arc holds; each pad's place on the arc by its turn
// about the Ram, so no two ways cross
procedure TMoonGame.SendOrbs;
begin
  var Pads := NearestFirst(PadsInSight, HeroCenter);
  if Length(Pads) > ThrowMostPads then
    SetLength(Pads, ThrowMostPads);
  var Pivots: TArray<TSdlFPoint> := [];
  for var Pad in Pads do
    Pivots := Pivots + [PadPivot(Pad)];
  var Places := PlanArc(ArcMiddle, Length(Pads));
  var Order := ArcOrder(ArcMiddle, Pivots);
  SetLength(FThrown, Length(Pads));
  for var i := 0 to High(Pads) do
  begin
    FThrown[i].Pad := Pads[i];
    FThrown[i].Wreck := -1;
    FThrown[i].Place := Places[Order[i]];
    FThrown[i].Struck := False;
  end;
  FThrow.Grip(Length(FThrown));
  FOrbs.BeginGrip(GripBeams);
end;

// The orbs have gripped a pad: its jets die, and it glides to its place,
// turning about the middle of its beam
procedure TMoonGame.SeizePad(ANumber: Integer);
begin
  var Pad := FThrown[ANumber].Pad;
  Pad.Doze;
  var Wreck := FWrecks.Hold(Pad, PadPivot(Pad), Pad.Placement.Width,
    Pad.PictureHeight, Pad.PictureHeight / 2 - PadBeamDepth / 2);
  FWrecks.Guide(Wreck, FThrown[ANumber].Place, GlideTicks);
  FThrown[ANumber].Wreck := Wreck;
  FThrow.PadHeld;
end;

// The middle of the hull as it stands, where the pads are hurled
function HullMiddle(ARam: TRam): TSdlFPoint;
begin
  Result.X := ARam.LeftAt(0) + ARam.Body.Middle.X;
  Result.Y := RamTop + ARam.Body.Middle.Y;
end;

// The silence: the heart stops of itself (TThrowScene.Beats), the hum is
// cut. No pad to throw, and the honeycomb crumbles at once.
procedure TMoonGame.BeginVolley;
begin
  FAudio.StopHeld(FSpinHum);
  FSpinHum.Channel := -1;
  if FThrow.AllStruck then
    CrumbleHoneycomb;
end;

// Off the arc, its jet burning, its orbs riding it
procedure TMoonGame.HurlPad(ANumber: Integer);
begin
  FWrecks.Hurl(FThrown[ANumber].Wreck, HullMiddle(FRam));
end;

// Each pad let go meets the honeycomb on its way of the last tick, as a
// bullet does. One that missed and flew off the screen counts as struck,
// with no blast: the scene does not wait for it, nor does the crumble.
procedure TMoonGame.StrikeHoneycomb;
begin
  for var i := 0 to High(FThrown) do
  begin
    var Thrown := FThrown[i];
    if Thrown.Struck or (Thrown.Wreck < 0) then
      Continue;
    var Wreck := FWrecks[Thrown.Wreck];
    if not Wreck.Hurled then
      Continue;
    var At: TSdlFPoint;
    if FRam.Block(Wreck.LastMiddle, Wreck.Middle, At) then
      BlowPad(i, At)
    else if Wreck.Gone then
    begin
      FThrown[i].Struck := True;
      FOrbs.Grip.Burn(i);
      FThrow.PadStruck;
      if FThrow.AllStruck then
        CrumbleHoneycomb;
    end;
  end;
end;

// A blast and a piece of the honeycomb broken off where the pad met it,
// its orbs burnt out in it; the last a big blast, and the honeycomb
// crumbles from the pieces outward
procedure TMoonGame.BlowPad(ANumber: Integer; const AAt: TSdlFPoint);
begin
  FThrown[ANumber].Struck := True;
  FWrecks.Smash(FThrown[ANumber].Wreck);
  FOrbs.Grip.Burn(ANumber);
  FRam.ShatterShield(AAt);
  FThrow.PadStruck;
  if not FThrow.AllStruck then
  begin
    FExplosions.Detonate(AAt.X, AAt.Y, ekMachine);
    FAudio.Play(RageBlastSoundFile);
    FShake.AddTrauma(ExploderTrauma);
    Exit;
  end;

  FExplosions.Detonate(AAt.X, AAt.Y, ekBoss);
  FAudio.Play(BottleSoundFile);
  FAudio.Play(RageBlastSoundFile);
  FAudio.Play(SweeperBlastSoundFile);
  FShake.AddTrauma(BossBlastTrauma);
  CrumbleHoneycomb;
end;

// The honeycomb goes out from the pieces broken off, and the track of the
// fight in the air starts, fading in under the blast
procedure TMoonGame.CrumbleHoneycomb;
const
  TrackFadeSeconds = 1.5;
begin
  FRam.Shield.Crumble;
  ChangeMusic(FRam.FlightTrack, TrackFadeSeconds);
end;

// The honeycomb down a breath ago: the front wheel breaks off with a crash
// and the hull drops onto its nose, scraping the road. He is let go onto
// the road, the controls his again - and from now on he can be wounded
procedure TMoonGame.ShedWheel;
begin
  FRam.ShedWheel;
  FHero.Release;
  FEclipse.StopSparing;
  FAudio.Play(BossCrashSoundFile);
  FAudio.Play(ScrapeSoundFile);
  FShake.AddTrauma(WheelShedTrauma);
end;

// The pads of his screen some of which the screen shows
function TMoonGame.PadsInSight: TArray<TPad>;
begin
  Result := [];
  for var Pad in FPads.Standing(FHero.Screen) do
    if (Pad.Right > 0) and (Pad.Left < ScreenWidth) then
      Result := Result + [Pad];
end;

// The beams of the pads the orbs take, held or not yet
function TMoonGame.GripBeams: TArray<TGripBeam>;
begin
  SetLength(Result, Length(FThrown));
  for var i := 0 to High(FThrown) do
  begin
    var Pad := FThrown[i].Pad;
    Result[i].Middle := PadPivot(Pad);
    Result[i].Spin := 0;
    Result[i].HalfWidth := Pad.Placement.Width / 2;
    Result[i].HalfDepth := PadBeamDepth / 2;
    if FThrown[i].Wreck < 0 then
      Continue;
    Result[i].Middle := FWrecks[FThrown[i].Wreck].Middle;
    Result[i].Spin := FWrecks[FThrown[i].Wreck].Spin;
  end;
end;

// The matter of his screen with the hull on it and, on the screen of the
// chase, the fangs: a fang gives its orbs off its tip, not off the box of
// its picture, which is mostly air
function TMoonGame.EclipseMatter: TMatter;
const
  FangTipWidth = 8;
begin
  Result := MatterAround;
  if FRam.Present then
    Result.Bodies := Result.Bodies + [HullBox];
  if FHero.Screen <> FLevel.FarPlane.Screen then
    Exit;
  var Def := FLevel.FarPlane;
  var Travel := FFarPlane.Offsets[fmFangs];
  for var Fang in FFangs.Fangs do
  begin
    var Middle: Single := Fang.X - Travel + Fang.W / 2;
    if (Middle < 0) or (Middle >= Def.ScreenWidth) then
      Continue;
    var Tip: TSdlFRect;
    Tip.X := Middle - FangTipWidth / 2;
    Tip.Y := Fang.Top;
    Tip.W := FangTipWidth;
    Tip.H := Def.ScreenHeight - Fang.Top;
    Result.Bodies := Result.Bodies + [Tip];
  end;
end;

// The box of the hull as it stands
function TMoonGame.HullBox: TSdlFRect;
begin
  Result.X := FRam.LeftAt(0);
  Result.Y := RamTop;
  Result.W := RamWidth;
  Result.H := RamHeight;
end;

function TMoonGame.RingProgress: TRingProgress;
begin
  Result.Gathered := FOrbs.MoonRite.Gathered;
  Result.Count := FOrbs.MoonRite.Count;
end;

// Where the beam comes down: his feet, under the middle of him
function TMoonGame.BeamFoot: TSdlFPoint;
begin
  Result.X := FHero.X + HeroSize / 2;
  Result.Y := FHero.Y;
end;

// The Ram brakes and the road runs down with it: the far plane, the fangs
// and the pads come to rest
procedure TMoonGame.BeginEclipse;
begin
  FEclipse.Start;
  FRam.BrakeToAStand;
  FBelt.Stop;
  ClearHeroOfHull;
end;

// Out of the hull with no wound, the way a touch would throw him
procedure TMoonGame.ClearHeroOfHull;
begin
  var Away: Integer;
  if FRam.InTheHull(HeroBody(FHero), Away) then
    FHero.Throw(Away);
end;

// The throw goes with it: he is let go, the orbs and the hum are gone.
// The orb launcher goes too: put away, its shroud, the hull's lives and their
// bar gone. The paused track goes on before a restart asks whether it plays
procedure TMoonGame.ClearEclipse;
begin
  FEclipse.Clear;
  FOrbs.MoonRite.Clear;
  FThrow.Clear;
  FThrown := nil;
  FOrbs.Grip.Clear;
  FHero.Release;
  FAudio.StopHeld(FSpinHum);
  FSpinHum.Channel := -1;
  FOrbLauncher.Clear;
  FOrbLauncherShroud.Clear;
  FHullLives.Clear;
  FOrbShots.Clear;
  FHero.UnstowGun;
  FAudio.ResumeMusic(0);
end;

// The decks of APads, one for one
function ShellDecks(const APads: TArray<TPad>): TArray<TShellDeck>;
begin
  SetLength(Result, Length(APads));
  for var i := 0 to High(APads) do
  begin
    Result[i].Left := APads[i].Left;
    Result[i].Right := APads[i].Right;
    Result[i].Top := APads[i].Top;
  end;
end;

// A tick of the Ram, carried out. The boss track starts as the head locks,
// unless it already plays - after a death it plays on. The heads'
// bullets are the monsters' own: they wound as theirs do, and the hero's
// shots can meet them.
procedure TMoonGame.TickRam;
begin
  var Target := Default(TRamTarget);
  Target.Alive := not FHero.Dead;
  Target.Body := HeroBody(FHero);
  Target.OnDeck := not FHero.InAir and (FHero.DeckUnderFeet <> nil);
  if FRam.Head = rhBunker then
  begin
    var Feet: TSdlFPoint;
    Feet.X := Target.Body.X + Target.Body.W / 2;
    Feet.Y := Target.Body.Y + Target.Body.H;
    Target.SecondAt := SecondShellMark(ShellDecks(FPads.Standing(FHero.Screen)),
      Feet, RamFloorY);
  end;
  if FPastLauncher and (FBargePad <> nil) then
  begin
    Target.Barges := MagnetBarges;
    Target.Harbour.X := FBargePad.Left + BargeLength / 2;
    Target.Harbour.Y := FBargePad.Top;
    Target.HarbourTopmost := RamFloorY - DriftReachY;
    Target.HullSpent := HullSpent;
    Target.ShellsAloft := FShells.Active;
  end;
  var HeadBefore := FRam.Head;
  var Cue := FRam.Tick(Target);
  if FPastLauncher and (FRam.AirTier >= AirDoorTier) then
    FPastAirDoor := True;
  FRamPainter.Tick(FBelt.Speed);
  CarryOutMagnet(Cue.Magnet);
  CarryOutCharge(Cue.Charge);
  CarryOutDive(Cue.Dive);
  CarryOutBreakup(Cue.Breakup);
  FFlock.Held := FRam.HoldsFlock;
  SmashUnderTheHull;
  ShatterKnockedOnTheAura;
  if Cue.Chase then
    FBelt.Start;
  if Cue.Rows then
    FDrift.BeginRows(FHero.Screen, FBelt.Travel);
  if Cue.Rumble then
  begin
    StopRamRumble;
    FRamRumble := FAudio.PlayLooped(RamRumbleSoundFile);
  end;
  if Cue.Hiss then
  begin
    StopRamRumble;
    FAudio.Play(RamHissSoundFile);
  end;
  if Cue.Whine then
    FAudio.Play(RamWhineSoundFile);
  if Cue.Alarm then
    FAudio.Play(PadHumSoundFile);
  if Cue.MortarRises then
    FAudio.Play(MortarRiseSoundFile);
  if Cue.Lob and FPastLauncher then
    LobAtHisDeck(Cue.LobFrom, Cue.LobAt)
  else if Cue.Lob then
  begin
    var At := Cue.LobAt;
    if Cue.LobForRoad then
      At := FShells.RoadMark(Cue.LobFrom, At.X,
        ShellDecks(FPads.Standing(FHero.Screen)));
    var Lobbed := FShells.Lob(Cue.LobFrom, At);
    if Cue.SecondLob and FShells.Lob(Cue.SecondLobFrom, Cue.SecondLobAt) then
      Lobbed := True;
    if Lobbed then
      FAudio.Play(ShellLobSoundFile);
  end;
  if Cue.Vent then
    FAudio.Play(RamHissSoundFile);
  if Cue.WheelLands then
    FAudio.Play(WheelLandSoundFile);
  if Cue.Ignite then
    FAudio.Play(JetFireSoundFile);
  if Cue.Hover then
  begin
    StopRamRumble;
    FRamRumble := FAudio.PlayLooped(JetHoverSoundFile);
  end;
  if Cue.ArmourDown then
    FAudio.Play(HoneycombDownSoundFile);
  if Cue.ArmourUp then
    FAudio.Play(HoneycombUpSoundFile);
  if Cue.Jolt > 0 then
    FShake.AddTrauma(Cue.Jolt);
  if Cue.Locked and not FAudio.Plays(FRam.Track) then
    ChangeMusic(FRam.Track);
  // The stone wakes to the fight as the first head locks, and the machine
  // is named
  if Cue.Locked then
  begin
    FStoneTank.Start;
    if FRamTitle.Current <> '' then
      FMessages.ShowBig(FRamTitle.Current, BigMessageTicks);
  end;
  if Cue.Shot then
  begin
    // A bullet's picture hangs a sprite over its point (BulletStretch)
    FMonsterBullets.NewBullet(Cue.ShotSpeed, Cue.ShotFrom.X,
      Cue.ShotFrom.Y + SpriteSize, Cue.ShotAngle, 0, True);
    FAudio.Play(CannonShotSoundFile);
  end;
  if Cue.Blast then
  begin
    if HeadBefore = rhBunker then
    begin
      FPastBunker := True;
      FEnergyGauge.Lift;
      NoteZoneReached;
    end;
    PayFeat(Cue.BlastAt.X, Cue.BlastAt.Y - SmallLineStep);
    FStoneTank.HeadDown(FOrbs.Energy);
    FExplosions.Detonate(Cue.BlastAt.X, Cue.BlastAt.Y, ekMachine);
    if Cue.Shock then
    begin
      FAudio.Play(BottleSoundFile);
      FAudio.Play(RageBlastSoundFile);
      FAudio.Play(SweeperBlastSoundFile);
    end
    else
      FAudio.Play(RageBlastSoundFile);
  end;
  // The row of the head's lives comes up with the terminal's key
  if Cue.RowCell then
    FAudio.Play(TerminalKeySoundFile);
  if Cue.Third then
    CallTheShuttle;
  FWrecks.Tick;
  FWreckPainter.Tick;
  ResolveThrownBarge;
  FPieces.Tick;
  TickWreckage;
  FCapsules.Ride(-FBelt.Speed);
  TickCapsules;
  FOrbs.Charge(FStoneTank.Tick(FOrbs.Energy));
end;

// The small barges the magnet may take: those the flock flies
function TMoonGame.MagnetBarges: TArray<TMagnetBarge>;
begin
  Result := [];
  for var i := 0 to High(FFlockPads) do
  begin
    var Pad := FFlockPads[i];
    if not FFlock.Flying(i) or FFlock.Knocked(i) or Pad.Dormant then
      Continue;
    var Barge: TMagnetBarge;
    Barge.Index := i;
    Barge.Left := Pad.Left;
    Barge.Top := Pad.Top;
    Barge.Width := Pad.Placement.Width;
    Barge.HeroAboard := HeroStandsOn(Pad);
    Result := Result + [Barge];
  end;
end;

// What the magnet did this tick, carried out: its first move lets the
// barge go and so starts the flock; a caught barge leaves the flock and
// is carried by the magnet from the next tick on, the hum rising
procedure TMoonGame.CarryOutMagnet(const ACue: TMagnetCue);
begin
  if ACue.Started then
    FBarge.Loose;
  if ACue.Caught then
  begin
    FFlock.Take(ACue.Barge);
    FMagnetPad := FFlockPads[ACue.Barge];
    FAudio.StopHeld(FMagnetHum);
    FMagnetHum := FAudio.PlayHeld(MagnetHumSoundFile);
  end;
  if ACue.Seized then
    SeizeMagnetBarge(ACue);
  if ACue.Thrown then
    ThrowMagnetBarge(ACue.Aim);
  FMagnetWay := Default(TSdlFPoint);
  if FRam.Magnet.Holds then
  begin
    FMagnetWay.X := FRam.Magnet.WayX;
    FMagnetWay.Y := FRam.Magnet.WayY;
  end;
end;

// The held barge snaps up to the magnet's face: its pad goes back to the
// pool and a wreck flies on in its picture, as the orbs of the throw took
// pads. A hero still on it in a lift is pressed: wounded, and knocked down
// and aside - the deck is gone from under him
procedure TMoonGame.SeizeMagnetBarge(const ACue: TMagnetCue);
begin
  var Pad := FMagnetPad;
  FMagnetPad := nil;
  if Pad = nil then
    Exit;
  var Pressed := ACue.Pressed and HeroStandsOn(Pad);
  var Aside := 1;
  if HeroCenter.X < Pad.Left + Pad.Placement.Width / 2 then
    Aside := -1;
  Pad.Doze;
  FFlock.GiveBack(ACue.Barge);
  FMagnetWreck := FWrecks.Hold(Pad, PadPivot(Pad), Pad.Placement.Width,
    Pad.PictureHeight, Pad.PictureHeight / 2 - PadBeamDepth / 2);
  var Snug := ACue.Snug;
  Snug.Y := Snug.Y + PadBeamDepth / 2;
  FWrecks.Guide(FMagnetWreck, Snug, MagnetPressTicks);
  FMagnetStruckHero := False;
  if not Pressed then
    Exit;
  HurtByRam;
  FHero.Knock(Aside);
end;

// The first throw of a level opens the first window: the hint is typed,
// once
procedure TMoonGame.ThrowMagnetBarge(const AAim: TSdlFPoint);
begin
  FAudio.StopHeld(FMagnetHum);
  FMagnetHum.Channel := -1;
  if FMagnetWreck < 0 then
    Exit;
  FWrecks.Fling(FMagnetWreck, AAim);
  FAudio.Play(MagnetThrowSoundFile);
  if FGlowHintTold then
    Exit;
  FGlowHintTold := True;
  FMessages.StartTerminal(Tr(STerminalHeader), Tr(SStrikeWhatGlows));
end;

// How far APoint is from the stretch AFrom - ATo
function ApartFromStretch(const APoint, AFrom, ATo: TSdlFPoint): Single;
begin
  var WayX: Single := ATo.X - AFrom.X;
  var WayY: Single := ATo.Y - AFrom.Y;
  var Share: Single := 0;
  var Span: Single := Sqr(WayX) + Sqr(WayY);
  if Span > 0 then
    Share := EnsureRange(((APoint.X - AFrom.X) * WayX +
      (APoint.Y - AFrom.Y) * WayY) / Span, 0, 1);
  Result := Hypot(APoint.X - (AFrom.X + WayX * Share),
    APoint.Y - (AFrom.Y + WayY * Share));
end;

// The barge the magnet threw, on its way of this tick: it has one chance
// at the hero - a wound unless his mercy holds, and the knock down and
// along its way - and flies on; on the main barge's deck it breaks. A ring
// that holds meets it first: it shatters there into shrapnel, and the
// ring pays for it.
procedure TMoonGame.ResolveThrownBarge;
begin
  if FMagnetWreck < 0 then
    Exit;
  var Wreck := FWrecks[FMagnetWreck];
  if not Wreck.Hurled then
    Exit;
  if Wreck.Gone then
  begin
    FMagnetWreck := -1;
    Exit;
  end;
  var Chance := not FHero.Dead and not FLanding.Running and
    not FMagnetStruckHero;
  var Apart := ApartFromStretch(HeroCenter, Wreck.LastMiddle, Wreck.Middle);
  if Chance and (Apart <= ThrownBargeRingReach) and
    (FOrbs.AuraOrbs >= AuraHoldsLeast) then
  begin
    FMagnetStruckHero := True;
    var At := FOrbs.RingToward(Wreck.Middle);
    SprayShrapnel(BreakThrownBarge(False));
    FOrbs.Blast(At, AuraBargeShare, AuraBargeReach);
    Exit;
  end;
  var Reached := Chance and (Apart <= ThrownBargeReach);
  if Reached then
  begin
    FMagnetStruckHero := True;
    if FHurtCooldown = 0 then
    begin
      HurtByRam;
      FHero.Knock(Sign(Wreck.Speed.X));
    end;
  end;
  if FBargePad = nil then
    Exit;
  var Deck := FBargePad.Body;
  var OverDeck := (Wreck.Middle.X >= Deck.X) and (Wreck.Middle.X <= Deck.X + Deck.W);
  var Crossed := (Wreck.Middle.Y >= Deck.Y - ThrownBargeSlack) and
    (Wreck.LastMiddle.Y <= Deck.Y + Deck.H);
  if OverDeck and Crossed then
    BreakThrownBarge(True);
end;

// Into pieces that fall and are gone; on the main barge's deck it only
// rocks it. Where it broke.
function TMoonGame.BreakThrownBarge(AOnDeck: Boolean): TSdlFPoint;
begin
  var Wreck := FWrecks[FMagnetWreck];
  var Broken := Default(TBrokenBarge);
  Broken.Pad := Wreck.Pad;
  Broken.Middle := FWrecks.PictureAt(FMagnetWreck, 1);
  Broken.Width := Wreck.Width;
  Broken.Height := Wreck.Height;
  Broken.Spin := Wreck.Spin;
  Broken.Speed := Wreck.Speed;
  FPieces.Shatter(Broken);
  FWrecks.Smash(FMagnetWreck);
  FMagnetWreck := -1;
  if AOnDeck then
    FBarge.Rock(BargeBlowDepth);
  FExplosions.Detonate(Broken.Middle.X, Broken.Middle.Y, ekBarrel);
  FAudio.Play(BossCrashSoundFile);
  FShake.AddTrauma(BargeBlowTrauma);
  Result := Broken.Middle;
end;

// An orb sank into a hot part: a life of the hull - none while he lies
// dead, so the win is never a corpse's. The last one ends the fight.
function TMoonGame.WoundHull: Boolean;
begin
  if FHero.Dead then
    Exit(False);
  Result := FHullLives.Wound;
  if Result and (FHullLives.Lives = 0) then
    EndTheFight;
end;

// The hull's last life is gone in the air: the fight is over. The flight's
// track is cut with the crack, the hull's bar goes, and from now on
// nothing wounds the hero; what flies at him bursts
// harmless, no small barge comes in, the barge the magnet held falls. The
// moon form comes off in its dark orbs, and they carry him onto the main
// barge if he is not on it.
procedure TMoonGame.EndTheFight;
begin
  if FLanding.Running then
    Exit;
  FLanding.Start;
  FAudio.StopMusic;
  FCurrentMusic := '';
  StopRamRumble;
  FHullLives.Retire;
  LetGoOfTheCatch;
  QuenchTheFire;
  FFlock.Close;
  FRam.Wreck;
  FHenshin.RemoveForm;
  CarryHeroAboard;
end;

// A barge in the magnet's beam falls as a knocked one does, burning; one
// seized - a wreck at its face - falls away under the screen; one thrown
// flies on
procedure TMoonGame.LetGoOfTheCatch;
begin
  FAudio.StopHeld(FMagnetHum);
  FMagnetHum.Channel := -1;
  if FMagnetPad <> nil then
  begin
    for var i := 0 to High(FFlockPads) do
      if FFlockPads[i] = FMagnetPad then
        FFlock.Drop(i, FMagnetPad.Left, FMagnetPad.Top);
    FMagnetPad := nil;
  end;
  FMagnetWay := Default(TSdlFPoint);
  if (FMagnetWreck < 0) or FWrecks[FMagnetWreck].Hurled then
    Exit;
  var Below := FWrecks[FMagnetWreck].Middle;
  Below.Y := ScreenHeight + DroppedWreckFall;
  FWrecks.Fling(FMagnetWreck, Below);
end;

// The monsters' bullets and the shrapnel burst where they fly, the shells
// in the air with a harmless bang
procedure TMoonGame.QuenchTheFire;
begin
  for var Enemy in FMonsterBullets.Bullets do
    if Enemy.Status = bsFlying then
      Enemy.StartBurst;
  for var i := 0 to ShellSlots - 1 do
    if FShells[i].State <> ssNone then
      FExplosions.Detonate(FShells[i].Middle.X, FShells[i].Middle.Y, ekBarrel);
  FShells.Clear;
end;

// Off whatever he is on, or out of the air, onto the main barge's deck -
// held by the orbs as the throw held him
procedure TMoonGame.CarryHeroAboard;
begin
  FLandingCarries := False;
  if FHero.Dead or (FBargePad = nil) or HeroAboard then
    Exit;
  FHero.Hold;
  var From: TSdlFPoint;
  From.X := FHero.X;
  From.Y := FHero.Y;
  FLandingCarry := PlanHoist(From, DeckSpot(From.X));
  FLandingCarryTicks := 0;
  FLandingCarries := True;
end;

// Where on the main barge's deck, as it is now, he comes down from AX:
// as near it as the deck goes, short of its ends
function TMoonGame.DeckSpot(AX: Single): TSdlFPoint;
begin
  var Least: Single := FBargePad.Left + LandingDeckInset;
  var Most: Single := FBargePad.Left + BargeLength - LandingDeckInset - HeroSize;
  Result.X := EnsureRange(AX, Least, Most);
  Result.Y := FBargePad.Top;
end;

// The deck goes on moving while he is carried: the way ends where it is
// now. On it, he is let go and stands.
procedure TMoonGame.TickLandingCarry;
begin
  if not FLandingCarries then
    Exit;
  Inc(FLandingCarryTicks);
  FLandingCarry.Place := DeckSpot(FLandingCarry.From.X);
  var At := FLandingCarry.At(FLandingCarryTicks);
  FHero.HoldAt(At.X, At.Y);
  if FLandingCarryTicks < FLandingCarry.Ticks then
    Exit;
  FLandingCarries := False;
  FHero.Release;
end;

// The end of the flight, carried out: the world slows, the small barges
// leave, the main barge berths and the road comes back - the barge docks
// against it in TickPier
procedure TMoonGame.TickLanding;
begin
  TickLandingCarry;
  FGate.Tick;
  TickTitles;
  var Stands := (FBelt.Speed = 0) and not FBelt.Running;
  var Cue := FLanding.Tick(FBelt.RampTravelLeft, Stands);
  if Cue.SlowsDown then
  begin
    FBelt.Run(0, LandingSlowTicks);
    FBarge.Berth(LandingBerthTicks);
    FFlock.Disperse;
    FAudio.Play(FlightDownSoundFile);
  end;
  if Cue.RoadIn and (FRoadPad <> nil) then
  begin
    FRoad.Arrive(Cue.RoadLeft);
    FRoadPad.Wake;
    FRoadPad.FlyTo(FRoad.PierLeft, RamFloorY, 0);
  end;
end;

// The titles' clock goes by the end track where the mixer tells its place
// and by the ticks where it does not. At the flash the logo flares, the
// screen jolts and the gate's lamp turns amber; at the flight's cue the
// camera leaves, and the fangs' row is rolled back under the eye. At the
// sky's cue the Earth sets out in the menu's sky; at the last screen's the
// mouse is his again; at the track's end the titles are done. From the sky
// on the menu ticks its logo itself
procedure TMoonGame.TickTitles;
begin
  if not FTitles.Running then
    Exit;
  var TrackSeconds: Double := NoTrackSeconds;
  if FAudio.Plays(EndMusicFile) then
    TrackSeconds := FAudio.MusicSeconds;
  var Cue := FTitles.Tick(TrackSeconds);
  if FTitles.LogoShown and not FTitles.AtTheStars then
    FMenu.Logo.Tick;
  if Cue.Flashes then
  begin
    FMenu.Logo.Flare(TitlesFlareStrength);
    FShake.AddTrauma(TitlesFlashTrauma);
    FGate.Promise;
  end;
  if Cue.FlightStarts then
    BeginFinale;
  // After the clock's tick: the row is rolled as far back as this tick's
  // frames will see
  if FTitles.Flying and not FTitles.AtTheStars then
    FFangs.FlyBack(EyeOffsets(1)[fmFangs]);
  if Cue.SkyComes then
    FMenu.ShowEarth;
  if Cue.LastComes and (FState = gsFinale) then
    BeginEnding;
  if Cue.TrackEnds then
    EndTitles;
end;

// The camera leaves: the keys and the mouse are his no more, and what he
// held is let go - he comes down where he is and stands
procedure TMoonGame.BeginFinale;
begin
  FState := gsFinale;
  ReleaseHeldKeys;
  FBonusActivateQueued := False;
end;

// The end track is over: the last screen gives way to the menu, and the
// menu - there already, or now - plays its theme
procedure TMoonGame.EndTitles;
begin
  FTitles.Clear;
  if FState = gsEnding then
    LeaveEndingForMenu
  else if FState = gsMenu then
    FAudio.PlayMusic(MenuMusicFile, mmLoop);
end;

// What the hull's end did this tick, carried out: the crack's flash and
// groan, the small blasts of the throe, its jets coughing, the burst and
// the series on its pieces
procedure TMoonGame.CarryOutBreakup(const ACue: TBreakupCue);
begin
  if ACue.Cracks then
  begin
    var Heart := FRam.HullMiddle;
    FExplosions.Detonate(Heart.X, Heart.Y, ekMachine);
    FAudio.Play(HullGroanSoundFile);
  end;
  if ACue.Pops then
  begin
    var At := FRam.ThroePopAt(ACue.PopPlace);
    FExplosions.Detonate(At.X, At.Y, ekBarrel);
    FAudio.Play(BottleSoundFile);
  end;
  if ACue.JetsCatch then
    FAudio.Play(JetFireSoundFile);
  if ACue.Breaks then
    BurstTheHull;
  if ACue.PieceBlows then
    BlowWreckPiece(ACue.Piece);
end;

// The hull is gone: its pieces fly from where it stood, and a boss's blast
// where its heart was, its after-pops with it; the end track comes in under
// them
procedure TMoonGame.BurstTheHull;
begin
  var Heart := FRam.HullMiddle;
  var Way: TSdlFPoint;
  Way.X := FRam.Flight.Pace;
  Way.Y := 0;
  FWreckage.Shatter(FRamPainter.Shatter, Heart, Way);
  FExplosions.Detonate(Heart.X, Heart.Y, ekBoss);
  FAudio.Play(HullBreakSoundFile);
  FAudio.Play(RageBlastSoundFile);

  FCurrentMusic := EndMusicFile;
  FAudio.PlayMusic(EndMusicFile, mmOnce);
  FTitles.Start;
end;

// A piece blows up where it flies - but not once it has fallen to the
// decks, where the blast would stand on the hero's head; one gone is spared
procedure TMoonGame.BlowWreckPiece(AIndex: Integer);
begin
  if (AIndex >= FWreckage.Count) or FWreckage[AIndex].Gone then
    Exit;
  if FWreckage[AIndex].Middle.Y > WreckBlastFloor then
    Exit;
  var At := FWreckage[AIndex].Middle;
  FExplosions.Detonate(At.X, At.Y, ekMachine);
  FAudio.Play(RageBlastSoundFile);
  FShake.AddTrauma(WreckBlastTrauma);
end;

// The pieces fall behind with the flight's wind, each burning where it is
// while it is on the screen; the smoke streams back
procedure TMoonGame.TickWreckage;
var
  Wounds: TArray<TBargeWound>;
begin
  FWreckage.Tick(FBelt.Speed);
  SetLength(Wounds, WreckParts);
  for var i := 0 to Min(FWreckage.Count, WreckParts) - 1 do
  begin
    Wounds[i].Burning := not FWreckage[i].Gone;
    Wounds[i].At := FWreckage[i].Middle;
  end;
  FWreckFire.Tick(Wounds, -FBelt.Speed * BargeSmokeWindShare);
end;

function BoxesMeet(const AFirst, ASecond: TSdlFRect): Boolean;
begin
  Result := (AFirst.X < ASecond.X + ASecond.W) and
    (ASecond.X < AFirst.X + AFirst.W) and
    (AFirst.Y < ASecond.Y + ASecond.H) and (ASecond.Y < AFirst.Y + AFirst.H);
end;

// What the charge did this tick, carried out: its sounds
procedure TMoonGame.CarryOutCharge(const ACue: TChargeCue);
begin
  if ACue.Warns then
  begin
    FChargeWashed := False;
    FAudio.Play(ChargeWarnSoundFile);
  end;
  if ACue.Rushes then
    FAudio.Play(ChargeRushSoundFile);
  if ACue.Brakes then
    FAudio.Play(ChargeBrakeSoundFile);
end;

// What the dive did this tick, carried out: the roar of its jets cut for
// the silence and back as they catch, its sounds, and the main barge
// rocked as it lands over it
procedure TMoonGame.CarryOutDive(const ACue: TDiveCue);
begin
  if ACue.Marks then
  begin
    StopRamRumble;
    FAudio.Play(ChargeWarnSoundFile);
  end;
  if ACue.Hushes then
  begin
    StopRamRumble;
    FAudio.Play(DiveCutSoundFile);
  end;
  if ACue.Drops then
    FAudio.Play(DiveFallSoundFile);
  if ACue.Lands then
  begin
    FAudio.Play(DiveSlamSoundFile);
    FBarge.Rock(DiveBlowDepth);
  end;
  if ACue.Relights then
  begin
    FAudio.Play(DiveRelightSoundFile);
    FRamRumble := FAudio.PlayLooped(JetHoverSoundFile);
  end;
end;

// While the hull runs low in a charge or a dive, the small barges it meets
// are smashed - in a dive into shrapnel too, but for one over the main
// barge - and the charge's wash rocks the main barge as it rams over it
procedure TMoonGame.SmashUnderTheHull;
var
  Sweep: TSdlFRect;
begin
  if not FRam.HullSweep(Sweep) then
    Exit;
  for var i := 0 to High(FFlockPads) do
  begin
    var Pad := FFlockPads[i];
    var Met := FFlock.Flying(i) and not Pad.Dormant and
      BoxesMeet(Sweep, Pad.Body);
    if not Met then
      Continue;
    var Middle := PadMiddle(Pad);
    var Speed: TSdlFPoint;
    Speed.X := FRam.Rolled;
    Speed.Y := FRam.Dive.Fall;
    SmashFlockBarge(i, Speed);
    if FRam.Dive.Running and not OverTheHarbour(Middle) then
      SprayShrapnel(Middle);
  end;
  if FChargeWashed or not FRam.Charge.Rams or (FBargePad = nil) then
    Exit;
  var Deck := FBargePad.Body;
  if (Sweep.X < Deck.X + Deck.W) and (Deck.X < Sweep.X + Sweep.W) then
  begin
    FChargeWashed := True;
    FBarge.Rock(ChargeWashDepth);
    FShake.AddTrauma(ChargeWashTrauma);
  end;
end;

// A small barge knocked off its path falls behind and sinks; one that
// falls into the hero's ring while it holds shatters on it into shrapnel,
// and the ring pays for it. Not the deck under his feet: it carries him
// down, the ring with him.
procedure TMoonGame.ShatterKnockedOnTheAura;
begin
  if FHero.Dead or FLanding.Running or (FOrbs.AuraOrbs < AuraHoldsLeast) then
    Exit;
  var Ring := FOrbs.RingBox;
  var Center := HeroCenter;
  var Underfoot := FHero.DeckUnderFeet;
  for var i := 0 to High(FFlockPads) do
  begin
    var Pad := FFlockPads[i];
    var Falls := FFlock.Flying(i) and FFlock.Knocked(i) and
      not Pad.Dormant and (Pad <> Underfoot);
    if not Falls or not BoxesMeet(Ring, Pad.Body) then
      Continue;
    var Body := Pad.Body;
    var Nearest: TSdlFPoint;
    Nearest.X := EnsureRange(Center.X, Body.X, Body.X + Body.W);
    Nearest.Y := EnsureRange(Center.Y, Body.Y, Body.Y + Body.H);
    var At := FOrbs.RingToward(Nearest);
    var Middle := PadMiddle(Pad);
    var Speed: TSdlFPoint;
    Speed.X := FFlock.WayX(i);
    Speed.Y := FFlock.WayY(i);
    SmashFlockBarge(i, Speed);
    SprayShrapnel(Middle);
    FOrbs.Blast(At, AuraBargeShare, AuraBargeReach);
    if FOrbs.AuraOrbs < AuraHoldsLeast then
      Exit;
  end;
end;

// Into pieces flung along ASpeed - the hull's way, or its own falling -
// its medkit gone with it
procedure TMoonGame.SmashFlockBarge(AIndex: Integer; const ASpeed: TSdlFPoint);
begin
  var Pad := FFlockPads[AIndex];
  var Broken := Default(TBrokenBarge);
  Broken.Pad := Pad;
  Broken.Middle := PadMiddle(Pad);
  Broken.Width := Pad.Placement.Width;
  Broken.Height := Pad.PictureHeight;
  Broken.Spin := FFlock.Heel(AIndex);
  Broken.Speed := ASpeed;
  FPieces.Shatter(Broken);
  FFlock.Smash(AIndex);
  Pad.Doze;
  DropFlockMedkit(AIndex);
  FExplosions.Detonate(Broken.Middle.X, Broken.Middle.Y, ekBarrel);
  FAudio.Play(BossCrashSoundFile);
  FShake.AddTrauma(BargeSmashTrauma);
end;

// The fan of 2008 about AMiddle. Its bullets come out right of and under
// the point it is given - 8 + t + Random(7) - 7 across, 8 + 2k down - and
// each is met a sprite over its own Y.
procedure TMoonGame.SprayShrapnel(const AMiddle: TSdlFPoint);
begin
  var MeanAcross: Single := 4 + (ShrapnelFan.Cols + 1) / 2;
  var MeanDown: Single := 8 + ShrapnelFan.Rows + 1;
  FMonsterBullets.SpawnFan(AMiddle.X - MeanAcross,
    AMiddle.Y + SpriteSize - MeanDown, ShrapnelFan);
end;

// A barge smashed over the main barge's deck is crushed with no shrapnel:
// from there the fan would rain on a hero standing under the hull, out of
// a barge hidden by it, too close to dodge
function TMoonGame.OverTheHarbour(const AMiddle: TSdlFPoint): Boolean;
begin
  if FBargePad = nil then
    Exit(False);
  var Deck := FBargePad.Body;
  Result := (AMiddle.X > Deck.X) and (AMiddle.X < Deck.X + Deck.W);
end;

// The chase: the road slides left under the Ram, and the world on it -
// the hero, in the air too, and the loot - rides along. The road went AWay
// at the head of the tick, before the pads, which carry what stands on them
procedure TMoonGame.TickBelt(AWay: Double);
begin
  if AWay = 0 then
    Exit;
  // Past the launcher the road is no more his: the pier carries him as a
  // deck, and in the air he is the barge's - a jump off it comes down on
  // it, not a belt's length to the left
  if not FHero.Dead and not FPastLauncher then
    FHero.RideBelt(AWay);
  FField.CarryLoot(FHero.Screen, AWay);
end;

procedure TMoonGame.StopRamRumble;
begin
  FAudio.StopHeld(FRamRumble);
  FRamRumble.Channel := -1;
end;

// The sweep of a charge or a dive strikes him once, on a deck or in the
// air: a wound, and the knock along the charge's way or aside from the
// dive, and down - likely off whatever he stood on
procedure TMoonGame.ResolveRamSweep;
begin
  if FHero.Dead then
    Exit;
  var Away: Integer;
  if not FRam.HullStrikes(HeroBody(FHero), Away) then
    Exit;
  HurtByRam;
  if FRam.Dive.Running then
    FHero.Knock(Away, DiveKnockWay)
  else
    FHero.Knock(Away, ChargeKnockWay);
end;

// Low after the dive, the fire of a hot jet burns him and throws him out
// of it, aside from the nozzle
procedure TMoonGame.ResolveRamFire;
begin
  if FHero.Dead then
    Exit;
  var Away: Integer;
  if not FRam.JetFireBurns(HeroBody(FHero), Away) then
    Exit;
  HurtByRam;
  FHero.Knock(Away, JetFireKnockWay);
end;

// The Ram throws a hero over its hull with a wound: falling back, one who
// comes down onto the road behind its stern; in the hunt, one it touches
// on the road - before its touch is asked, which the flight is then out of
// (Game.Ram)
procedure TMoonGame.ResolveRamThrowOver;
begin
  if FHero.Dead then
    Exit;
  var OnRoad := not FHero.InAir and (FHero.DeckUnderFeet = nil);
  var Throw: TOverTheHull;
  if not FRam.ThrowsOverTheHull(HeroBody(FHero), OnRoad, Throw) then
    Exit;
  HurtByRam;
  FHero.Fling(Throw.Side, Throw.Way);
end;

// Any touch wounds and throws the hero off - but a hero on a pad is out of
// its way (Game.Ram). A hull off the road does not throw him up into
// itself: it knocks him down and aside
procedure TMoonGame.ResolveRamContact;
begin
  if FHero.Dead then
    Exit;
  var OnDeck := not FHero.InAir and (FHero.DeckUnderFeet <> nil);
  var Away: Integer;
  if not FRam.Contact(HeroBody(FHero), OnDeck, FHero.InAir, Away) then
    Exit;
  HurtByRam;
  if FRam.Flight.Stage in [tkRising, tkHanging, tkCarried] then
    FHero.Knock(Away)
  else
    FHero.Throw(Away);
end;

// A wheel the Ram has shed wounds and throws him as the hull's touch
// does, away from its middle
procedure TMoonGame.ResolveWheelContact;
begin
  if FHero.Dead then
    Exit;
  var Body := HeroBody(FHero);
  var Wheel := FRam.Wheel;
  if not Wheel.Touches(Body) then
    Wheel := FRam.RearWheel;
  if not Wheel.Touches(Body) then
    Exit;
  HurtByRam;
  FHero.Throw(Wheel.AwaySide(Body));
end;

procedure TMoonGame.HurtByRam;
begin
  if FHurtCooldown > 0 then
    Exit;
  FMessages.AddTicker(Tr(SHurtByMonster), TickerNoticeTicks);
  FAudio.Play(PainSoundFile);
  HurtHero;
end;

// The sweeper's shock wave throws the hero clear as a touch does, but
// takes no life: only the moment of mercy and the throw (Game.Ram)
procedure TMoonGame.ResolveRamWave;
begin
  if FHero.Dead then
    Exit;
  var Away: Integer;
  if not FRam.WaveStrikes(HeroBody(FHero), Away) then
    Exit;
  GrantMercy(HurtMercyTicks);
  FHero.Throw(Away);
end;

// Every pad of the screen the sweeper's wave has reached is gone, and a
// wreck flies off in its picture; a death rewinds the pads
procedure TMoonGame.KnockOffPads;
begin
  for var Pad in FPads.Standing(FHero.Screen) do
  begin
    var Middle := Pad.Middle;
    Middle.X := Middle.X + Pad.Left;
    Middle.Y := Middle.Y + Pad.Top;
    if not FRam.WaveReaches(Middle) then
      Continue;
    Pad.Doze;
    FWrecks.Launch(Pad, Middle, Pad.Placement.Width, Pad.PictureHeight,
      FRam.BlastAt, FRam.WaveReach);
  end;
end;

// The bunker's shells, after the pads' tick and before the hero's: a pad
// a shell bursts on is knocked off, and whoever stood on it falls this
// tick (as KnockOffPads). The decks are the pads standing on the screen.
procedure TMoonGame.TickShells(AWay: Single);
begin
  FShells.HasRoad := not FPastLauncher;
  if FPastLauncher then
  begin
    TickShellsAloft;
    Exit;
  end;
  if FShells.Active = 0 then
  begin
    FShellPainter.Tick(AWay);
    Exit;
  end;
  var Pads := FPads.Standing(FHero.Screen);
  var Cue := FShells.Tick(ShellDecks(Pads), AWay);
  FShellPainter.Tick(AWay);
  // Two shells of a pair may burst on one long pad in one tick: one wreck
  var Knocked: TArray<Boolean>;
  SetLength(Knocked, Length(Pads));
  for var Burst in Cue.Bursts do
  begin
    var Pad := Pads[Burst.Deck];
    if not Knocked[Burst.Deck] then
    begin
      Knocked[Burst.Deck] := True;
      var Middle := Pad.Middle;
      Middle.X := Middle.X + Pad.Left;
      Middle.Y := Middle.Y + Pad.Top;
      Pad.Doze;
      FWrecks.Launch(Pad, Middle, Pad.Placement.Width, Pad.PictureHeight,
        Burst.At, ShellBurstReach);
    end;
    FBlasts.Add(TBlast.Create(Burst.At, ShellBlast));
    FExplosions.Detonate(Burst.At.X, Burst.At.Y, ekBarrel);
    FAudio.Play(BottleSoundFile);
    FShake.AddTrauma(ShellBurstTrauma);
  end;
end;

// The caller's number of a deck a mortar's shell rides: a small barge in
// the flock by its place in the pool, the main barge one past them;
// NoCarrier for any other pad
function TMoonGame.ShellCarrierOf(const APad: TPad): Integer;
begin
  if APad = nil then
    Exit(NoCarrier);
  if APad = FBargePad then
    Exit(Length(FFlockPads));
  for var i := 0 to High(FFlockPads) do
    if (FFlockPads[i] = APad) and FFlock.Flying(i) then
      Exit(i);
  Result := NoCarrier;
end;

// Aloft the mortar's shell goes at the deck under his feet and rides it:
// none when he stands on no barge
procedure TMoonGame.LobAtHisDeck(const AFrom, AFeet: TSdlFPoint);
begin
  if FHero.Dead or FHero.InAir then
    Exit;
  var Deck := FHero.DeckUnderFeet;
  var Carrier := ShellCarrierOf(Deck);
  if Carrier = NoCarrier then
    Exit;
  var At := AFeet;
  At.Y := Deck.Top;
  if FShells.Lob(AFrom, At, Carrier, AirLobRise) then
    FAudio.Play(ShellLobSoundFile);
end;

// Aloft: the shells ride the barges they were lobbed at; the decks are the
// pads standing on the screen but the one in the magnet. A burst on a
// small barge knocks it off its path - whoever stays on it goes with it;
// on the main barge it only rocks it. Either way a blast, as on the road.
procedure TMoonGame.TickShellsAloft;
begin
  if FShells.Active = 0 then
  begin
    FShellPainter.Tick(0);
    Exit;
  end;
  for var i := 0 to High(FFlockPads) do
    if FFlock.Flying(i) then
      FShells.Carry(i, FFlock.WayX(i), FFlock.WayY(i));
  FShells.Carry(Length(FFlockPads), FBarge.Way, FBarge.WayDown);
  var Pads: TArray<TPad> := [];
  for var Pad in FPads.Standing(FHero.Screen) do
    if Pad <> FMagnetPad then
      Pads := Pads + [Pad];
  var Cue := FShells.Tick(ShellDecks(Pads), 0);
  FShellPainter.Tick(0);
  for var Burst in Cue.Bursts do
  begin
    var Carrier := ShellCarrierOf(Pads[Burst.Deck]);
    if Carrier = Length(FFlockPads) then
      FBarge.Rock(ShellRockDepth)
    else if Carrier <> NoCarrier then
      FFlock.Knock(Carrier, Burst.At.X - (Pads[Burst.Deck].Left +
        Pads[Burst.Deck].Placement.Width / 2));
    FBlasts.Add(TBlast.Create(Burst.At, ShellBlast));
    FExplosions.Detonate(Burst.At.X, Burst.At.Y, ekBarrel);
    FAudio.Play(BottleSoundFile);
    FShake.AddTrauma(ShellBurstTrauma);
  end;
end;

// A shell that runs into the hero, in the air or rolling, bursts on him:
// a wound, and its blast for whoever else is near
procedure TMoonGame.ResolveShellContact;
begin
  if FHero.Dead then
    Exit;
  var At: TSdlFPoint;
  if not FShells.Strikes(HeroBody(FHero), At) then
    Exit;
  FBlasts.Add(TBlast.Create(At, ShellBlast));
  FExplosions.Detonate(At.X, At.Y, ekBarrel);
  FAudio.Play(BottleSoundFile);
  FShake.AddTrauma(ShellBurstTrauma);
  if FHurtCooldown > 0 then
    Exit;
  FMessages.AddTicker(Tr(SHurtByMonster), TickerNoticeTicks);
  FAudio.Play(PainSoundFile);
  HurtHero;
end;

// The bunker's column of exhaust burns whoever is in it
procedure TMoonGame.ResolveRamColumn;
begin
  if FHero.Dead or (FHurtCooldown > 0) or
    not FRam.ColumnHolds(HeroBody(FHero)) then
    Exit;
  FMessages.AddTicker(Tr(SHurtByMonster), TickerNoticeTicks);
  FAudio.Play(PainSoundFile);
  HurtHero;
end;

// A head's lives have passed into their next third: the shuttle drops a
// medkit - the hunter's onto whichever of its pads stands farther from
// the hero, in the gun's sights; the sweeper's onto the road at the wall
// away from the Ram, under its closed ceiling; the bunker's onto the road
// ahead of the hero, where he runs to keep up
procedure TMoonGame.CallTheShuttle;
begin
  var Mark: TSdlFPoint;
  if FRam.Head = rhBunker then
    Mark := MedkitAheadMark
  else if (FRam.Head <> rhHunter) or not TryPickMedkitPad(Mark) then
    Mark := MedkitWallMark;
  FCapsules.Drop(Mark.X, Mark.Y);
end;

// The middle of the deck of the hunter's pad farther from the hero; False
// when the level names none still standing
function TMoonGame.TryPickMedkitPad(out AMark: TSdlFPoint): Boolean;
begin
  Result := False;
  var HeroX := HeroCenter.X;
  var Farthest: Single := -1;
  for var Tag in FRamMedkitPads do
  begin
    var Pad := FPads.FindTagged(Tag);
    if (Pad = nil) or Pad.Dormant then
      Continue;
    var MiddleX: Single := Pad.Left + Pad.Placement.Width / 2;
    if Abs(MiddleX - HeroX) <= Farthest then
      Continue;
    Farthest := Abs(MiddleX - HeroX);
    AMark.X := MiddleX;
    AMark.Y := Pad.Top;
    Result := True;
  end;
end;

function TMoonGame.MedkitWallMark: TSdlFPoint;
begin
  Result.X := MedkitWallGap;
  if FRam.Left + RamWidth / 2 < ScreenWidth / 2 then
    Result.X := ScreenWidth - MedkitWallGap;
  Result.Y := RamFloorY;
end;

// Short of the Ram standing at the right wall
function TMoonGame.MedkitAheadMark: TSdlFPoint;
begin
  Result.X := HeroCenter.X + MedkitAhead;
  if Result.X > FRam.Left - MedkitWallGap then
    Result.X := FRam.Left - MedkitWallGap;
  if Result.X < MedkitWallGap then
    Result.X := MedkitWallGap;
  Result.Y := RamFloorY;
end;

// A capsule lands with the clack of a pad, and opens on a medkit
procedure TMoonGame.TickCapsules;
begin
  var Cue := FCapsules.Tick;
  FCapsulePainter.Tick;
  if Cue.Landed then
    FAudio.Play(PadClackSoundFile);
  for var Mark in Cue.Opened do
    StandMedkitOn(Mark);
end;

// Its feet on AMark, in the field from now on: a pickup like any other
procedure TMoonGame.StandMedkitOn(const AMark: TSdlFPoint);
begin
  FField.SpawnStanding(MedkitMonsterId, '', FHero.Screen,
    AMark.X - SpriteSize / 2, AMark.Y, '', False);
end;

// The hunter's eye or the top of its head takes the bullet: sparks off
// the lens, a ping, a life gone
function TMoonGame.BulletStruckRamHunter(const ABullet: TBullet): Boolean;
begin
  var Stretch := BulletStretch(ABullet);
  var At: TSdlFPoint;
  Result := FRam.StrikeHunter(Stretch.Start, Stretch.Finish, At);
  if not Result then
    Exit;
  ABullet.Status := bsInactive;
  if FRam.Landed then
    FStoneTank.Wound(1 / FRam.FullLives);
  var Strike := Default(TStrike);
  Strike.X := At.X;
  Strike.Y := At.Y;
  Strike.SpeedX := ABullet.DX;
  Strike.SpeedY := ABullet.DY;
  FaceFromCenter(Strike, FRam.LensPoint);
  SoundArmorHit(FImpacts.Land(Strike));
end;

// The sweeper's barrels take the bullet - sparks, a ping, a life gone -
// or, climbing, a plate under them takes it into its light
function TMoonGame.BulletStruckRamBarrels(const ABullet: TBullet): Boolean;
begin
  var Stretch := BulletStretch(ABullet);
  var At: TSdlFPoint;
  var Guarded: Boolean;
  Result := FRam.StrikeBarrels(Stretch.Start, Stretch.Finish, At, Guarded);
  if not Result then
    Exit;
  ABullet.Status := bsInactive;
  if Guarded then
    Exit;
  if FRam.Landed then
    FStoneTank.Wound(1 / FRam.FullLives);
  var Strike := Default(TStrike);
  Strike.X := At.X;
  Strike.Y := At.Y;
  Strike.SpeedX := ABullet.DX;
  Strike.SpeedY := ABullet.DY;
  FaceFromCenter(Strike, FRam.BarrelsPoint);
  SoundArmorHit(FImpacts.Land(Strike));
end;

// The bunker takes the bullet through its open hatch - sparks, a ping, a
// life gone - or its lid or honeycomb takes it into its light
function TMoonGame.BulletStruckRamBunker(const ABullet: TBullet): Boolean;
begin
  var Stretch := BulletStretch(ABullet);
  var At: TSdlFPoint;
  var Guarded: Boolean;
  Result := FRam.StrikeBunker(Stretch.Start, Stretch.Finish, At, Guarded);
  if not Result then
    Exit;
  ABullet.Status := bsInactive;
  if Guarded then
    Exit;
  if FRam.Landed then
    FStoneTank.Wound(FRam.HitShare);
  var Strike := Default(TStrike);
  Strike.X := At.X;
  Strike.Y := At.Y;
  Strike.SpeedX := ABullet.DX;
  Strike.SpeedY := ABullet.DY;
  FaceFromCenter(Strike, FRam.HatchPoint);
  SoundArmorHit(FImpacts.Land(Strike));
end;

// The shield takes the bullet into its light; the hull loses nothing.
// The honeycomb gone, the magnet, the bare hull, the nozzles under it and
// the wheels it has shed throw the bullet off in sparks, as a tank's
// armour does, and lose nothing either - but for an orb of the orb
// launcher that meets the magnet while it is hot: it sinks in and takes a
// life of the hull, while it has one
function TMoonGame.BulletStruckRam(const ABullet: TBullet): Boolean;
begin
  var Stretch := BulletStretch(ABullet);
  var At: TSdlFPoint;
  Result := FRam.Block(Stretch.Start, Stretch.Finish, At);
  if Result then
  begin
    ABullet.Status := bsInactive;
    Exit;
  end;
  var Rapid := FRam.HullStruckWithin(RapidHitTicks);
  var Normal: TSdlFPoint;
  Result := FRam.StrikeMagnet(Stretch.Start, Stretch.Finish, At, Normal);
  var Sinks := Result and FRam.Magnet.Soft and (ABullet.Look = blOrb);
  if not Result then
  begin
    Result := FRam.StrikeNozzles(Stretch.Start, Stretch.Finish, At, Normal);
    Sinks := Result and FRam.NozzlesSoft and (ABullet.Look = blOrb);
  end;
  if Sinks and WoundHull then
  begin
    ABullet.Status := bsInactive;
    FAudio.Play(OrbHitSoundFile);
    Exit;
  end;
  if not Result then
    Result := FRam.StrikeHull(Stretch.Start, Stretch.Finish, At, Normal) or
      FRam.StrikeWheel(Stretch.Start, Stretch.Finish, At, Normal);
  if not Result then
    Exit;
  ABullet.Status := bsInactive;
  var Strike := Default(TStrike);
  Strike.X := At.X;
  Strike.Y := At.Y;
  Strike.SpeedX := ABullet.DX;
  Strike.SpeedY := ABullet.DY;
  Strike.NormalX := Normal.X;
  Strike.NormalY := Normal.Y;
  Strike.Rapid := Rapid;
  SoundArmorHit(FImpacts.Land(Strike));
end;

// A tick of the wall cannons, carried out: the rules are Game.Cannons'
procedure TMoonGame.TickCannons;
begin
  if not FCannons.Active then
    Exit;
  var Body := Default(TSdlFRect);
  if not FHero.Dead then
    Body := HeroBody(FHero);
  var Cue := FCannons.Tick(TrialAct, Body, FOrbs.TakesAt);
  if Cue.Hum then
    FAudio.Play(PadHumSoundFile);
  if Cue.Shot then
    FAudio.Play(CannonShotSoundFile);
  if Cue.YieldSleep then
    TellYieldBank(scSleep);
  if Cue.YieldWake then
    TellYieldBank(scWake);
  for var Strike in Cue.Strikes do
    LandCannonStrike(Strike);
  // The mercy window holds against a round as it does against a bullet
  if Cue.HeroHit and not FHero.Dead and (FHurtCooldown = 0) then
  begin
    FMessages.AddTicker(Tr(SHitByBullet), TickerNoticeTicks);
    FAudio.Play(PainSoundFile);
    HurtHero;
  end;
  if Cue.Blast then
    BlowCannons(Cue);
end;

// The bank of shelves in the cannons' way: into the wall, or out to hold
procedure TMoonGame.TellYieldBank(ACall: TShelfCall);
var
  Command: TShelfCommand;
begin
  Command := Default(TShelfCommand);
  Command.Call := ACall;
  Command.Run.Kind := pgHold;
  FPads.TellBank(FCannons.YieldBank, Command, Default(TBankTelling),
    HeroCenter.X);
end;

// Sparks off a cannon's steel, thrown back the way the shot came from:
// the cannon on the left faces right
procedure TMoonGame.LandCannonStrike(const APoint: TSdlFPoint);
begin
  var Strike := Default(TStrike);
  Strike.X := APoint.X;
  Strike.Y := APoint.Y;
  Strike.NormalX := 1;
  if APoint.X > ScreenWidth / 2 then
    Strike.NormalX := -1;
  SoundArmorHit(FImpacts.Land(Strike));
end;

// The end of their scene: decoration only - it wounds no one
procedure TMoonGame.BlowCannons(const ACue: TCannonCue);
begin
  for var Point in ACue.BlastPoints do
    FExplosions.Detonate(Point.X, Point.Y, ekMachine);
  FAudio.Play(RageBlastSoundFile);
  FShake.AddTrauma(CannonBlastTrauma);
  FCannonSmoke := CannonSmokeTicks;
end;

// A fan of sparks off the rim that struck, with its flash, and thinner
// ones along the wall on either side. Those land as rapid hits - no
// flash of their own, or the light piles up white. A body flung at a
// wall throws far more than a bullet: every fan gets extra sparks.
procedure TMoonGame.ThrowCrashSparks(const ACrash: TPilotCrash);
const
  FansPerSide = 7;
  FanGap = 2; // units between two fans
  RimExtraSparks = 27;
  SideExtraSparks = 6;
var
  Strike: TStrike;
begin
  Strike := Default(TStrike);
  Strike.X := ACrash.X;
  Strike.Y := ACrash.Y;
  Strike.SpeedX := ACrash.SpeedX;
  Strike.SpeedY := ACrash.SpeedY;
  Strike.NormalX := ACrash.NormalX;
  Strike.NormalY := ACrash.NormalY;
  Strike.ExtraSparks := RimExtraSparks;
  FImpacts.Land(Strike);

  Strike.Rapid := True;
  Strike.ExtraSparks := SideExtraSparks;
  for var i := -FansPerSide to FansPerSide do
  begin
    if i = 0 then
      Continue;
    // Along the wall: the normal turned a quarter
    Strike.X := ACrash.X - ACrash.NormalY * i * FanGap;
    Strike.Y := ACrash.Y + ACrash.NormalX * i * FanGap;
    FImpacts.Land(Strike);
  end;
end;

procedure TMoonGame.PayDodgePrize(const ABoss: TMonster);
begin
  // A dash through a corpse touches nobody, yet nothing was dodged
  if FHero.Dead then
    Exit;
  var Prize := ABoss.Def.Boss.DodgePrize;
  if Prize = '' then
    Exit;
  FField.SpawnOn(Prize, ABoss.Screen, FHero.X, FHero.Y);
end;

procedure TMoonGame.DrainMonsterEvents;
begin
  for var i := FField.Monsters.Count - 1 downto 0 do
  begin
    var Monster := FField.Monsters[i];
    var Event := Monster.DrainEvent;
    while Event <> meNone do
    begin
      case Event of
        meDied:
          begin
            if Monster.DiesInScene then
            begin
              // Smitten, it comes here with no reward before it
              BeginDiscDeath(Monster);
              Event := Monster.DrainEvent;
              Continue;
            end;
            // Everything dies through TakeDamage, so pickups chirp here
            // too (medic/gun of 2008); tank and boss carry two sounds -
            // the double explosion plays both, verbatim 903-925
            for var Name in Monster.Def.DeathSounds do
              FAudio.Play(Name);
            if (Monster.Def.Id = GravelMonsterId) and
              (Monster.Screen = FGravelScreen) then
              FTrial.NoteGravelKilled;
            if (FWaveMonster <> '') and (Monster.Def.Id = FWaveMonster) and
              (Monster.Screen = FGravelScreen) then
              FTrial.NoteWaveKilled;
            if Monster.Def.Boss.EndsLevelOnDeath then
              FShake.AddTrauma(BossBlastTrauma)
            else if Monster.Def.Blast.Enabled then
              FShake.AddTrauma(ExploderTrauma);
          end;
        meHenshin:
          // The boss dropped below 2/3 - three seconds of countdown,
          // then the ceremony; the ice form arrives when the rite of
          // orbs is through
          FHenshin.StartCountdown;
        meBossBreaks:
          BeginDiscRage(Monster);
        meBossRage:
          begin
            // 'Сменить музыку' of 2008 (868-869): the rage track loops
            // until the boss dies or the hero does
            FAudio.PlayMusic(Monster.Def.Boss.RageMusic, mmLoop);
            FShake.AddTrauma(BossBlastTrauma);
            // The armor bursts as the rage wave leaves it: a wreck's
            // blast, not the death's - the boss flies on
            FExplosions.Detonate(Monster.X + SpriteSize / 2,
              Monster.Y - SpriteSize / 2, ekMachine);
            if not Monster.Def.Boss.RageScene then
              FAudio.Play(RageBlastSoundFile);
          end;
        meBossWantsMinion:
          // The weighted table of AddMonstOnBoss1 (medkit counted
          // twice) rains reinforcements - and mercy - from the sky
          FField.SpawnFromSky(Monster.Def.Boss.PickSpawn,
            Monster.Screen);
        meBossCrashed:
          begin
            FShake.AddTrauma(BossCrashTrauma);
            FAudio.Play(BossCrashSoundFile);
            ThrowCrashSparks(Monster.LastCrash);
            FPads.Shove(Monster.Screen, Monster.LastCrash.Blow, LapHolds);
          end;
        meBossOwesPrize:
          PayDodgePrize(Monster);
        meBurst:
          // No blow killed it: the blast is sent out here
          RewardMonsterKill(Monster);
        meLevelComplete:
          begin
            // The suit comes off in a ring of orbs, the victory track
            // plays over the wreckage, and 'ToEndLev := 400' (949) starts
            // the walk-out timer - Update loads the next level when it dries
            FHenshin.RemoveForm;
            FAudio.PlayMusic(VictoryMusicFile, mmOnce);
            FEndLevelTimer := LevelEndLingerTicks;
          end;
      end;
      Event := Monster.DrainEvent;
    end;
  end;
end;

procedure TMoonGame.Update(ADeltaSeconds: Double);
begin
  // In every state: a fade-out runs on under the menu
  FAudio.Tick;
  if FState in [gsMenu, gsIntro] then
  begin
    // Only the sky moves; the world below is frozen. The story screen
    // keeps the same live sky - in 2008 it WAS the menu, text on top
    FMenu.Tick;
    if FState = gsIntro then
      FBriefing.Tick;
    if (FState = gsIntro) and FBriefing.KeyStruck then
      FAudio.Play(TerminalKeySoundFile);
    // Past the last screen the titles go on with their track, to its end
    if (FState = gsMenu) and FTitles.LastShown then
      TickTitles;
    Exit;
  end;
  // At the stars and on the last screen the world is left behind: the sky
  // of the menu and the titles' clock go on
  var LeftBehind := (FState = gsFinale) and FTitles.AtTheStars;
  if LeftBehind or (FState = gsEnding) then
  begin
    FMenu.Tick;
    TickTitles;
    Exit;
  end;

  FMessages.Tick;
  if FMessages.TerminalKeyStruck then
    FAudio.Play(TerminalKeySoundFile);
  FVitals.Tick(FHeroHealth, FHurtCooldown > 0);
  FMarks.Tick(FHeroHealth, FHurtCooldown > 0, FHero.Screen);
  FBossBar.Tick(BossOn(FField, FHero.Screen));
  if FBonusNagTicks > 0 then
    Dec(FBonusNagTicks);
  var SlotInsists := not FBonusLearned or (FHeroHealth <= BonusNagHealth);
  FCharge.Tick(FScore, FKillStreak, FBonus, SlotInsists);
  FGoRight.Tick;
  TickZoneSnap;
  // Down to 0 and no further: below 0 is no victory at all
  if FVictoryLeft > ADeltaSeconds then
    FVictoryLeft := FVictoryLeft - ADeltaSeconds
  else if FVictoryLeft > 0 then
    FVictoryLeft := 0;
  FShake.Tick; // before the level switch: the boss's blast rides the walk-out
  TickUpheaval;
  // 'if EndLev then ToEndLev--' (moon.dpr 525-528): the level is won,
  // the hero lingers; when the timer dries up the campaign moves on.
  // Everything below touches the OLD level's objects - hence the hard
  // exit right after the switch.
  if FEndLevelTimer > 0 then
  begin
    Dec(FEndLevelTimer);
    if FEndLevelTimer = 0 then
    begin
      AdvanceToNextLevel;
      Exit;
    end;
  end;
  // Enough points on the meter and an empty slot: the roulette spins (531)
  if FRouletteHeld > 0 then
    Dec(FRouletteHeld)
  else if (FScore >= BonusCost) and (FBonus = bkNone) then
    AwardRandomBonus;
  ActivateQueuedBonus;

  // 'if GravelAttack then GravAttack' (545) sat right after the
  // roulette - same slot here
  TickGravelAttack;

  // Poll held keys every tick, verbatim input model of 2008. In the
  // henshin the keys are not his: a key held through it acts once
  // he is let go
  if not FHero.Held then
  begin
    if FHeldLeft then
      FHero.Command(hcGoLeft)
    else
      FHero.Command(hcStopLeft);
    if FHeldRight then
      FHero.Command(hcGoRight)
    else
      FHero.Command(hcStopRight);
    if FHeldJump then
      FHero.Command(hcJump)
    else
      FHero.Command(hcStopJump);
    if FHeldDown and not HeroOnTheHarbour then
      FHero.Command(hcDrop);
  end;

  // The burst's inhale: the world stands, the hero, his arms and the pads
  // go on - but the road of a chase stands with the world
  var WorldStands := FOrbs.Holding;
  // The road before the pads: the pads of a chase ride it
  var BeltWay: Double := 0;
  if not WorldStands then
  begin
    FBelt.Tick;
    BeltWay := -FBelt.Speed;
    FFarPlane.Tick(FBelt.Speed / BeltCruise);
    // Under the titles' eye the row follows the eye (TickTitles)
    if not FTitles.Flying then
      FFangs.Tick(FFarPlane.Offsets[fmFangs]);
  end;

  // The road that runs out and the barge, before the pads they move
  TickPier(BeltWay);
  // The pads go first: their riders move with them, then by themselves.
  // A shelf told to spare the hero asks where he stands.
  var HeroDeck: TPad := nil;
  if not FHero.Dead then
    HeroDeck := FHero.DeckUnderFeet;
  FPads.Tick(FHero.Screen, HeroDeck, BeltWay);
  if FBelt.Running then
  begin
    var DriftCue := FDrift.Tick(FHero.Screen, FBelt.Travel);
    for var Mark in DriftCue.Medkits do
      StandMedkitOn(Mark);
    if DriftCue.RowsIn then
      FRam.RowsArrived;
  end;
  if FPads.CornerTurned then
    FAudio.Play(PadClickSoundFile);
  if FPads.PairDocked then
    FAudio.Play(PadClackSoundFile);
  if FPads.ShelfLatched then
    FAudio.Play(ShelfLatchSoundFile);
  // After the pads' tick, before the hero's: one gone from under him this
  // tick drops him
  KnockOffPads;
  // After the pads: the eye rides the one it lies on
  TickDiscDeath;
  if not WorldStands then
    TickShells(BeltWay);
  FHero.Tick;
  if FHeldFire and FHero.Fire then
  begin
    FAudio.Play(WeaponShotSounds[FHero.WeaponType]);
    if FHero.WeaponType = DupletWeapon then
      FShake.AddTrauma(DupletShotTrauma);
  end;

  if not WorldStands then
  begin
    // The dying disc's field holds all that is not the hero
    if FDiscScene.HoldsWorld then
      FField.TickHeld(FHero.Screen)
    else
      FField.Tick(FHero.Screen, Round(FHero.X), Round(FHero.Y),
        FMonsterBullets);
    TickDiscRage;
    DrainMonsterEvents;
  end;

  BendIntoDisc(FHero.Bullets);
  BendIntoDisc(FMonsterBullets);
  FHero.Bullets.Update;
  if not WorldStands then
    FMonsterBullets.Update;
  FExplosions.Tick;
  FImpacts.Tick;
  FArrivals.Tick;
  FOrbs.Tick;
  // After the rite and the burst: what they tell this tick, the ceremony
  // hears this tick
  FHenshin.Tick;
  var HeroPose := FHero.Pose;
  var HeroSeeds := FShroudPainter.SeedsOf(HeroPose.Frame);
  // The uptake first: what comes in feeds the shroud's light, and the
  // light then fades by a tick
  FUptake.Tick(HeroPose, HeroSeeds);
  FSphere.Tick(HeroCenter);
  FShroud.Tick(HeroPose, HeroSeeds);
  FOrbs.TickAfterCeremony;
  FEnergyGauge.Tick(FOrbs.Energy);
  FVitals.Wing := FEnergyGauge.WingWidth;
  TickHeartbeat;
  TickEclipse;
  TickThrow;
  TickLanding;
  TickOrbLauncher;
  if FArmorPings.WaitTicks > 0 then
    Dec(FArmorPings.WaitTicks);
  ResolveHeroBulletHits;
  FOrbShots.Tick(FHero.Bullets.Bullets);
  // Before the monster half: an orb takes a bullet ahead of the hero
  FOrbs.Strike;
  BurstStoppedShells;
  ResolveBlasts;
  FExplosions.StrikeShards(ShardStruck);
  ResolveMonsterBulletHits;
  ResolveMonsterContact;
  ResolveSphereContact;
  GiveSpherePip;
  if not WorldStands then
  begin
    TickCannons;
    TickBelt(BeltWay);
    TickRam;
  end;
  ResolveCannonContact;
  // From the hull's burst on nothing of the fight touches him
  if not FLanding.Running then
  begin
    ResolveRamSweep;
    ResolveRamFire;
    ResolveRamThrowOver;
    ResolveRamContact;
    ResolveWheelContact;
    ResolveRamWave;
    ResolveRamColumn;
    ResolveShellContact;
  end;
  // The verdicts of the tick are in; the dead watch no events and direct
  // no arena - the restart re-arms the screen anyway
  if not FHero.Dead then
  begin
    // The last of the screen is dead once the scene has blown it up
    if not FDiscScene.HoldsWorld then
      FDirector.Tick(FHero.Screen, FField);
    FArena.Tick(FHero.Screen, FField);
    if FArena.Warned then
      FAudio.Play(PadHumSoundFile);
  end;
  // Before the dynamics: a craft it moves moves this tick
  FScenes.Tick(FHero.Screen, SceneStage);
  FShake.AddTrauma(FScenes.Trauma);
  FShake.AddTrauma(FScenes.TakeJolt);
  // After the monsters have moved: smoke must leave a monster where this
  // frame draws it, not a tick behind
  FDynamics.Tick(FHero.Screen);
  FShake.AddTrauma(FDynamics.TakeJolt);
  if FHurtCooldown > 0 then
    Dec(FHurtCooldown);
  if FHero.Dead then
  begin
    Dec(FGameOverTimer);
    if FGameOverTimer <= 0 then
      RestartLevel;
  end;

  HandleScreenTransitions;
  HandlePitFall;

  UpdateInspectorCaption;
end;

// The hero and his shroud, on the hero's shake channel, lifted with the
// deck under his feet and taken along with it across
procedure TMoonGame.DrawHeroInShroud(AShake: TSdlPoint; ASlide, ALift,
  AAlpha: Single);
begin
  FShroudPainter.DrawUnder(FDynamics.Canvas, AShake, ALift, AAlpha);
  FSprites.Origin := AShake;
  FSprites.FineX := ASlide;
  FSprites.FineY := ALift;
  if not FShroud.Assembling then
    FHero.Draw(FSprites);
  FShroudPainter.DrawBody(AShake, ALift, AAlpha);
  // The strips make the body, the arm stays his own
  if FShroud.Assembling then
    FHero.DrawArm(FSprites);
  FSprites.FineX := 0;
  FSprites.FineY := 0;
  FShroudPainter.DrawOver(FDynamics.Canvas, AShake, ALift, AAlpha);
end;

// The hero as the burst's bare figure: the mask of his frame, where the
// frame stands
procedure TMoonGame.DrawHeroSilhouette(AShake: TSdlPoint; ASlide, ALift: Single);
var
  Figure: TBurstFigure;
begin
  var Pose := FHero.Pose;
  Figure.Mask := FShroudPainter.MaskOf(Pose.Frame);
  Figure.Frame.X := Pose.Left + AShake.X + ASlide;
  Figure.Frame.Y := Pose.Top + AShake.Y + ALift;
  Figure.Frame.W := HeroSize;
  Figure.Frame.H := HeroSize;
  Figure.Mirrored := Pose.Mirrored;
  FOrbs.DrawSilhouette(FDynamics.Canvas, Figure);
end;

procedure TMoonGame.ClearFrame;
begin
  SDL_SetRenderDrawColor(FRenderer, FrameBackground.R, FrameBackground.G,
    FrameBackground.B, FrameBackground.A);
  SDL_RenderClear(FRenderer);
end;

procedure TMoonGame.Render(ARenderer: PSdlRenderer; AAlpha: Double);
begin
  SnapZone(AAlpha);
  ClearFrame;

  case FState of
    gsMenu:
      FMenu.Draw(AAlpha);
    gsIntro:
      begin
        // 2008 typed the story right over the living menu sky - same
        // stars and moon, no logo, text on top
        FMenu.DrawSky(AAlpha);
        FBriefing.Draw(Tr(SPressAnyKey));
      end;
    gsEnding:
      DrawEnding(AAlpha);
    gsPlaying:
      begin
        DrawWorld(AAlpha);
        DrawHud(AAlpha);
      end;
    gsFinale:
      DrawFinale(AAlpha);
  end;

  DrawAtlasOverlay;
end;

// The bars beside the frame lose their light with it: left as they are,
// they would be the brightest thing on a dark window
procedure TMoonGame.DimBars(AGloom: Single);
begin
  var Left: Single := 1 - AGloom;
  SDL_SetRenderDrawColor(FRenderer, Round(FrameBackground.R * Left),
    Round(FrameBackground.G * Left), Round(FrameBackground.B * Left),
    FrameBackground.A);
  SDL_RenderClear(FRenderer);
end;

procedure TMoonGame.DrawGloom(AGloom: Single);
begin
  SDL_SetRenderDrawBlendMode(FRenderer, SdlBlendModeBlend);
  SDL_SetRenderDrawColor(FRenderer, 0, 0, 0, Round(255 * AGloom));
  SDL_RenderFillRectF(FRenderer, nil);
end;

// The world under the HUD: straight to the window, or through a texture
// while something bends it. With no texture it is drawn unbent
procedure TMoonGame.DrawWorld(AAlpha: Double);
begin
  if (FDiscPainter <> nil) and FDiscPainter.BlowShows(AAlpha) then
  begin
    DrawDiscBlow(AAlpha);
    Exit;
  end;
  var Gloom := FUpheaval.GloomAt(AAlpha);
  if Gloom > 0 then
    DimBars(Gloom);

  var Bend := FUpheaval.BendAt(AAlpha);
  var Bent := not Bend.Still and
    FBendTarget.Open(Unbanked, NoDrop, FrameBackground);
  DrawFarLayers(AAlpha);
  DrawPlayLayers(AAlpha);
  if Bent then
  begin
    FBendTarget.CloseBent(FBendMesh, Bend);
    DrawDiscLight(AAlpha);
  end;

  if Gloom > 0 then
    DrawGloom(Gloom);
  DrawDiscDeath(AAlpha);
end;

// Only the played world slows: the menu keeps its own time
function TMoonGame.Pace: Double;
begin
  if FState = gsPlaying then
    Result := FUpheaval.Pace
  else
    Result := inherited Pace;
end;

procedure TMoonGame.TickUpheaval;
begin
  FUpheaval.Tick;
  if FUpheaval.Struck then
    FShake.AddTrauma(BossBlastTrauma);
end;

// ---------------------------------------------------------------------------
// The death of the disc (DiscDeath.Scene)
// ---------------------------------------------------------------------------

// Loaded now: the last shot of the fight is no time to stop on pictures
procedure TMoonGame.WarmDiscDeath;
begin
  for var Monster in FField.Monsters do
    if Monster.Def.Boss.DeathScene then
      DeathArtOf(Monster.Disc.Art);
end;

// The last shot: a wreck's blast on the rim, the music gone, and from here
// on the scene has it
procedure TMoonGame.BeginDiscDeath(const ADisc: TMonster);
const
  ArcSpots = 90;
  MusicFadeSeconds = 0.8;
begin
  if FDiscScene.Running then
    Exit;
  ClearDiscRage;
  var Heart := ADisc.Disc.Pose.Center;
  FDyingDisc := ADisc;
  FDiscScene.Start(Heart, DegToRad(ADisc.Disc.Pose.Angle),
    DegToRad(ADisc.Disc.SpinRate));

  var Dice: TXorShift;
  Dice.Seed := RollDiceSeed;
  var Faces := HarvestSpots(MatterAround, Heart, ArcSpots, Dice);
  var Spots: TArray<TSdlFPoint>;
  SetLength(Spots, Length(Faces));
  for var i := 0 to High(Faces) do
  begin
    Spots[i].X := Faces[i].X;
    Spots[i].Y := Faces[i].Y;
  end;
  FreeAndNil(FDiscPainter);
  FDiscPainter := TDiscDeathPainter.Create(FRenderer, FDiscScene,
    DeathArtOf(ADisc.Disc.Art));
  FDiscPainter.Prepare(Spots, RollDiceSeed);

  FExplosions.Detonate(Heart.X, Heart.Y, ekMachine);
  FShake.AddTrauma(BossCrashTrauma);
  FAudio.FadeOutMusic(MusicFadeSeconds);
  FAudio.Play(RageBlastSoundFile);
  FDiscSound := FAudio.PlayHeld(DiscFallSoundFile);
end;

procedure TMoonGame.TickDiscDeath;
begin
  FDiscScene.Tick(HeroCenter);
  if FDiscScene.BendDue then
    FUpheaval.Start(FDiscScene.Heart, FDiscScene.PlanLeft);
  if FDiscScene.Blew then
    StrikeDiscBlow;
  if FDiscScene.EyeLands then
    FAudio.Play(PadClackSoundFile);
  if FDiscScene.EyeOpens then
    FAudio.Play(DiscEyeSoundFile);
end;

// The robot is gone, and the kill is the hero's from now on; the shake is
// the upheaval's
procedure TMoonGame.StrikeDiscBlow;
begin
  FAudio.StopHeld(FDiscSound);
  FDiscSound := FAudio.PlayHeld(DiscBlastSoundFile);
  FMonsterBullets.Clear;
  for var Pad in FPads.Standing(FHero.Screen) do
    Pad.SwingFrom(FDiscScene.Heart);
  if FDyingDisc = nil then
    Exit;
  FDyingDisc.FinishScene;
  RewardMonsterKill(FDyingDisc);
  FDyingDisc := nil;
end;

// Before the field is reborn: the scene's pictures and its robot are the
// field's
procedure TMoonGame.ClearDiscDeath;
begin
  if not FDiscScene.Running then
    Exit;
  FDiscScene.Clear;
  FreeAndNil(FDiscPainter);
  FDyingDisc := nil;
  FAudio.StopHeld(FDiscSound);
  FDiscSound.Channel := -1;
end;

// ---------------------------------------------------------------------------
// The rage of the disc (DiscRage.Scene)
// ---------------------------------------------------------------------------

// Its first row of lives is gone: for all the hero can see it is dead
procedure TMoonGame.BeginDiscRage(const ADisc: TMonster);
const
  MusicFadeSeconds = 0.25;
begin
  if ADisc.Disc = nil then
    Exit;
  FRagingDisc := ADisc;
  FDiscRage.Start(ADisc.Disc.Pose.Center, RollDiceSeed);
  FreeAndNil(FRagePainter);
  FRagePainter := TDiscRagePainter.Create(FRenderer, FDiscRage,
    DeathArtOf(ADisc.Disc.Art), RollDiceSeed);
  FShake.AddTrauma(BossCrashTrauma);
  FAudio.FadeOutMusic(MusicFadeSeconds);
  FRageSound := FAudio.PlayHeld(RageWhirlSoundFile);
end;

// It goes on while the hero is on the robot's screen: elsewhere the robot
// is not ticked either
procedure TMoonGame.TickDiscRage;
const
  SeatTrauma = 0.3;
begin
  if not RageShows then
    Exit;
  FDiscRage.Tick(DegToRad(FRagingDisc.Disc.Pose.Angle));
  FRagePainter.Tick(FRagingDisc.Disc.Pose.Center);
  FRagingDisc.Whirl(FDiscRage.SpinScale);
  if FDiscRage.Breaks then
    BreakDiscShell;
  if FDiscRage.Wakes then
  begin
    FRagingDisc.WakeEye;
    FRageSound := FAudio.PlayHeld(RageGatherSoundFile);
  end;
  if FDiscRage.Seated > 0 then
  begin
    FRagingDisc.Gather(FDiscRage.PlatesSeated / ShellPlates);
    FShake.AddTrauma(SeatTrauma);
    FAudio.Play(PadClackSoundFile);
  end;
  if FDiscRage.Blazes then
    BlazeDisc;
end;

procedure TMoonGame.BreakDiscShell;
begin
  FRagingDisc.ShedShell;
  FExplosions.Detonate(FDiscRage.Heart.X, FDiscRage.Heart.Y, ekMachine);
  FShake.AddTrauma(BossBlastTrauma);
  FAudio.StopHeld(FRageSound);
  FAudio.Play(RageBreakSoundFile);
end;

// The track, the shake and the wreck's shards come with meBossRage, as with
// any boss
procedure TMoonGame.BlazeDisc;
begin
  FAudio.StopHeld(FRageSound);
  FAudio.Play(RageBlazeSoundFile);
  FRagingDisc.FinishTransforming(FMonsterBullets);
end;

// Before the field is reborn, and as the death begins
procedure TMoonGame.ClearDiscRage;
begin
  if not FDiscRage.Running then
    Exit;
  FDiscRage.Clear;
  FreeAndNil(FRagePainter);
  FRagingDisc := nil;
  FAudio.StopHeld(FRageSound);
  FRageSound.Channel := -1;
end;

function TMoonGame.RageShows: Boolean;
begin
  Result := FDiscRage.Running and (FRagingDisc <> nil) and
    (FRagingDisc.Screen = FHero.Screen) and (FRagingDisc.Life = mlAlive);
end;

function TMoonGame.DiscSeat(AAlpha: Single): TShellSeat;
begin
  var Last := FRagingDisc.Disc.LastPose;
  var Next := FRagingDisc.Disc.Pose;
  Result.X := Last.Center.X + (Next.Center.X - Last.Center.X) * AAlpha;
  Result.Y := Last.Center.Y + (Next.Center.Y - Last.Center.Y) * AAlpha;
  Result.Angle := DegToRad(Last.Angle + (Next.Angle - Last.Angle) * AAlpha);
end;

// A bullet's picture hangs a sprite above its Y
procedure TMoonGame.BendIntoDisc(const ABurst: TBurst);
begin
  if not FDiscScene.Pulls then
    Exit;
  for var Bullet in ABurst.Bullets do
  begin
    if Bullet.Status <> bsFlying then
      Continue;
    // Named: a floating-point type is inferred as Extended
    var WayX: Double := Bullet.DX;
    var WayY: Double := Bullet.DY;
    if FDiscScene.Swallows(Bullet.X, Bullet.Y - SpriteSize, WayX, WayY) then
      Bullet.Status := bsInactive;
    Bullet.DX := WayX;
    Bullet.DY := WayY;
  end;
end;

// Between the last shot and the waking it is iron and no more
function TMoonGame.BulletStruckDeadDisc(const ABullet: TBullet): Boolean;
begin
  Result := FDiscScene.Lifeless and (FDyingDisc <> nil) and
    BulletInMonsterBox(ABullet, FDyingDisc);
  if Result then
    SpendBullet(ABullet, FDyingDisc);
end;

// What the disc and its blast light up; past full the world is lit twice
procedure TMoonGame.DrawDiscLight(AAlpha: Single);
const
  FirstLight: TSdlColor = (R: 115; G: 191; B: 255; A: 0);
  SecondLight: TSdlColor = (R: 153; G: 204; B: 255; A: 0);
begin
  var Strength := FDiscScene.LightAt(AAlpha);
  if Strength <= 0 then
    Exit;
  var Light := FirstLight;
  Light.A := Round(255 * Min(Strength, 1.0));
  FBendTarget.AddLight(FBendMesh, Light);
  if Strength <= 1 then
    Exit;
  Light := SecondLight;
  Light.A := Round(255 * Min(Strength - 1, 1.0));
  FBendTarget.AddLight(FBendMesh, Light);
end;

procedure AddTraces(const ABurst: TBurst; AHostile: Boolean;
  const ATraces: TList<TShotTrace>);
var
  Trace: TShotTrace;
begin
  for var Bullet in ABurst.Bullets do
  begin
    if Bullet.Status <> bsFlying then
      Continue;
    var Stretch := BulletStretch(Bullet);
    Trace.From := Stretch.Start;
    Trace.Till := Stretch.Finish;
    Trace.Hostile := AHostile;
    ATraces.Add(Trace);
  end;
end;

procedure TMoonGame.DrawDiscDeath(AAlpha: Single);
begin
  if FDiscPainter = nil then
    Exit;
  var Traces := TList<TShotTrace>.Create;
  try
    if FDiscScene.Pulls then
    begin
      AddTraces(FHero.Bullets, False, Traces);
      AddTraces(FMonsterBullets, True, Traces);
    end;
    FDiscPainter.Draw(FShake.Offset(scWorld), Traces.ToArray, AAlpha);
  finally
    Traces.Free;
  end;
end;

// The screen as black shapes: its walls, row by row, its pads and the hero.
// They stand where the well holds them, or they would leap home and back
procedure TMoonGame.DrawDiscBlow(AAlpha: Single);
var
  Stage: TBlowStage;
  Box: TSdlFRect;
begin
  var Matter := MatterAround;
  Stage.Boxes := Matter.Bodies;
  Box.W := TileSize;
  Box.H := TileSize;
  for var Row := 0 to ScreenRows - 1 do
    for var Col := 0 to ScreenCols - 1 do
    begin
      if not Matter.Cells[Row, Col] then
        Continue;
      Box.X := Col * TileSize;
      Box.Y := Row * TileSize;
      Stage.Boxes := Stage.Boxes + [Box];
    end;

  var Pose := FHero.Pose;
  Stage.Hero := FShroudPainter.MaskOf(Pose.Frame);
  Stage.HeroPlace.X := Pose.Left;
  Stage.HeroPlace.Y := Pose.Top;
  Stage.HeroPlace.W := HeroSize;
  Stage.HeroPlace.H := HeroSize;
  Stage.HeroMirrored := Pose.Mirrored;
  var Bend := FUpheaval.BendAt(AAlpha);
  var Bent := not Bend.Still and
    FBendTarget.Open(Unbanked, NoDrop, FrameBackground);
  FDiscPainter.DrawBlowStage(Stage);
  if Bent then
    FBendTarget.CloseBent(FBendMesh, Bend);
  FDiscPainter.DrawBlowTears;
end;

// Held in the throw, he sways: drawn by it, as a deck lifts him
function TMoonGame.HeroLiftAt(AAlpha: Single): Single;
begin
  Result := FHero.DeckLift(AAlpha) + FThrow.Sway(AAlpha);
end;

// What lies behind the play layer, back to front. The backdrop stands
// still - what a jolt bares at the edge is sky, not void
procedure TMoonGame.DrawFarLayers(AAlpha: Double);
begin
  FSprites.Origin := NoShake;
  DrawBackdrop(AAlpha);
  // The haze bends the still backdrop where its pad has been jolted
  // to: placed with the world, it reads the backdrop as it stands
  FDynamics.Draw(FHero.Screen, FShake.Offset(scWorld), AAlpha,
    dlBackdrop);
  FDynamics.Draw(FHero.Screen, SkyOrigin(AAlpha), AAlpha, dlSky);
  DrawFangs(AAlpha);
end;

// The play layer back to front, each part on its own shake channel
procedure TMoonGame.DrawPlayLayers(AAlpha: Double);
begin
  FDynamics.Draw(FHero.Screen, FShake.Offset(scWorld), AAlpha, dlAloft);
  FSprites.Origin := FShake.Offset(scWorld);
  // Objects stand on the tiles, so they jolt with them - a still
  // ship over a shaking floor would float
  // Past the launcher the belt's road is gone: what is left of it is
  // the road end's, tile by tile, and at point B there is none
  FObjects.Draw(FHero.Screen, FBelt.TravelAt(AAlpha), not FPastLauncher);
  if FRoadPainter <> nil then
    FRoadPainter.Draw(FSprites, FRoad, RamFloorY, AAlpha);
  // On the road's far end, behind all that passes over the road
  if FGatePainter <> nil then
    FGatePainter.Draw(FSprites, FDynamics.Canvas, RamFloorY, AAlpha);
  // On the road, behind the pads: it drives behind them
  FRamPainter.DrawSmoke(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FRamPainter.DrawBody(FSprites, AAlpha);
  // What is left of the hull, each piece in its fire and smoke
  FWreckagePainter.Draw(FSprites.Origin, AAlpha);
  FWreckFire.Draw(FDynamics.Canvas, FSprites.Origin, AAlpha);
  // The pads in the depth with what hangs on them, then the pads
  // in front, which pass before both
  FPads.Draw(FHero.Screen, AAlpha, plDeep);
  FDynamics.DrawSunk(FHero.Screen, FSprites.Origin, AAlpha);
  FPads.Draw(FHero.Screen, AAlpha, plFront);
  // Where the shells come down, on the decks and the road
  FShellPainter.DrawRings(FDynamics.Canvas, FSprites.Origin, AAlpha);
  // The knocked barges burning, before the figures
  FBargeFire.Draw(FDynamics.Canvas, FSprites.Origin, AAlpha);
  // The pads knocked off, before the pads in front of them no more
  FWreckPainter.DrawFire(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FWreckPainter.DrawBodies(FSprites, AAlpha);
  FPiecePainter.Draw(FSprites.Origin, AAlpha);
  FDynamics.Draw(FHero.Screen, FSprites.Origin, AAlpha, dlBack);
  FTiles.DrawTiles(FHero.Screen);
  FExplosions.DrawSmoke(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FCannons.DrawBodies(FSprites, AAlpha);
  FSprites.Origin := FShake.Offset(scMonsters);
  FUptakePainter.DrawBehind(FField, FHero.Screen, FSprites.Origin, AAlpha);
  FOrbLauncherShroudPainter.DrawUnder(FDynamics.Canvas, FSprites.Origin, 0, AAlpha);
  if RageShows then
    FRagePainter.DrawUnder(DiscSeat(AAlpha), FSprites.Origin, AAlpha);
  FField.Draw(FSprites, FHero.Screen, AAlpha);
  if RageShows then
    FRagePainter.DrawOver(DiscSeat(AAlpha), FSprites.Origin, AAlpha);
  FOrbLauncherShroudPainter.DrawBody(FSprites.Origin, 0, AAlpha);
  FOrbLauncherShroudPainter.DrawOver(FDynamics.Canvas, FSprites.Origin, 0, AAlpha);
  FUptakePainter.DrawLoot(FDynamics.Canvas, FField, FHero.Screen,
    FSprites.Origin, AAlpha);
  FSpherePainter.DrawSphere(FDynamics.Canvas, FHero.Screen,
    FSprites.Origin, AAlpha);
  FCapsulePainter.Draw(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FField.DrawSmoke(FDynamics.Canvas, FHero.Screen, FSprites.Origin,
    AAlpha);
  FField.DrawSparks(FDynamics.Canvas, FHero.Screen, FSprites.Origin,
    AAlpha);
  FDynamics.Draw(FHero.Screen, FSprites.Origin, AAlpha, dlFront);
  // The eclipse: the world under the dark, the Ram's eye through it;
  // the hero, his orbs and the HUD over it
  FEclipsePainter.DrawDark(AAlpha);
  FRamPainter.DrawEyeOverDark(FShake.Offset(scWorld), AAlpha,
    FEclipse.Darkness(AAlpha));
  FEclipsePainter.DrawRipple(HeroCenter, FHeartbeat.SinceBeat(AAlpha),
    AAlpha);
  FEclipsePainter.DrawBeam(BeamFoot, FHeartbeat.Pulse(AAlpha), AAlpha);
  FOrbs.DrawBehind(FDynamics.Canvas, FShake.Offset(scWorld), AAlpha);
  var HeroShake := FShake.Offset(scHero);
  var HeroLift := HeroLiftAt(AAlpha);
  var HeroSlide := FHero.DeckSlide(AAlpha);
  FOrbs.DrawVeil(FDynamics.Canvas, HeroShake);
  // The burst's inhale: a bare figure stands for the hero and his
  // shroud
  if FOrbs.Inhaling then
    DrawHeroSilhouette(HeroShake, HeroSlide, HeroLift)
  else
    DrawHeroInShroud(HeroShake, HeroSlide, HeroLift, AAlpha);
  FUptakePainter.DrawOver(FDynamics.Canvas, FHero.Pose, HeroShake, HeroLift,
    AAlpha);
  FSpherePainter.DrawOver(FDynamics.Canvas, HeroCenter, HeroShake, AAlpha);
  FSprites.Origin := FShake.Offset(scWorld);
  // In the pull of the dying disc the bullets are lights over the dark
  if not FDiscScene.Pulls then
    FHero.Bullets.Draw(FSprites);
  FOrbShots.Draw(FDynamics.Canvas, FSprites.Origin, AAlpha);
  if not FDiscScene.Pulls then
    FMonsterBullets.Draw(FSprites);
  FShellPainter.DrawShells(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FCannons.DrawLight(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FWreckPainter.DrawLight(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FRamPainter.DrawLight(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FOrbs.DrawOrbs(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FExplosions.Draw(FDynamics.Canvas, FSprites.Origin, AAlpha);
  FImpacts.Draw(FDynamics.Canvas, FShake.Offset(scMonsters), AAlpha);
  FArrivals.Draw(FDynamics.Canvas, FShake.Offset(scMonsters), AAlpha);
  // The titles stand in the world, over all that moves in it
  FTitlesPainter.Draw(FShake.Offset(scWorld), AAlpha);
end;

// The frame of the titles' flight: the far layers under the eye, the play
// layer cast off to the right by its nearness, all of it lowered by the
// eye's pitch and banked by its bank; the sun's flare over it, level on
// the window; the dark of the path's end over all; no HUD. Through the
// target the play layer rides off by whole pixels; with no target it is
// cut at the flight's first frame, and the frame is neither lowered nor
// banked. The sky of the menu comes over the dark; once the path is flown
// it is all there is, with the lines at the stars
procedure TMoonGame.DrawFinale(AAlpha: Double);
begin
  if FTitles.PathFlown then
  begin
    ClearFrameBlack;
    DrawTitlesSky(AAlpha);
    DrawFlightReadout(AAlpha);
    Exit;
  end;
  var Path := FTitles.EyeAt(AAlpha, FlightStand(AAlpha));
  var CastOff: Single := -FlightEye(AAlpha).Ride * FLevel.FarPlane.PlayNearness;
  var Drop: Single := FLevel.FarPlane.Camera.Focal * Tan(DegToRad(Path.Pitch));
  var Framed := (FFrameTarget <> nil) and FFrameTarget.Open(Path.Bank, Drop, FlightSky);
  DrawFarLayers(AAlpha);
  if Framed and (CastOff < FrameWidth) then
  begin
    FFrameTarget.ShiftLayers(CastOff, 0);
    DrawPlayLayers(AAlpha);
  end;

  var Sun := FLevel.FarPlane.Sun;
  var SunAt: TSdlFPoint;
  SunAt.X := Sun.X;
  SunAt.Y := Sun.Y;
  if Framed then
  begin
    FFrameTarget.Close;
    SunAt := FFrameTarget.ScreenPoint(Sun.X, Sun.Y);
  end;
  var Cover := FLevel.FarPlane.SunCover(EyeOffsets(AAlpha), FlightEye(AAlpha));
  FFlarePainter.Draw(FlareAt(FTitles.FlareSince(AAlpha), Cover), SunAt);

  FTitlesPainter.DrawDark(AAlpha);
  if FTitles.AtTheStars then
    DrawTitlesSky(AAlpha);
  DrawFlightReadout(AAlpha);
end;

// The menu's sky as the titles have it - the stars and the nebula coming
// in, the whole of it standing as high as the eye has still to rise - and
// the phrases and the credits over it
procedure TMoonGame.DrawTitlesSky(AAlpha: Double);
var
  View: TSkyView;
begin
  View.Stars := FTitles.StarsLevel(AAlpha);
  View.Nebula := FTitles.NebulaLevel(AAlpha);
  View.Rise := FTitles.SkyRise(AAlpha) * FLevel.FarPlane.Camera.Focal;
  FMenu.DrawSkyAs(AAlpha, View);
  FTitlesPainter.DrawAtTheStars(AAlpha);
end;

// The sky of the titles stands on black, not on the frame's own blue
procedure TMoonGame.ClearFrameBlack;
begin
  SDL_SetRenderDrawColor(FRenderer, FlightSky.R, FlightSky.G, FlightSky.B,
    FlightSky.A);
  SDL_RenderClear(FRenderer);
end;

// The place of the city's strip in the middle of the screen where the
// world stands, between the ticks
function TMoonGame.FlightStand(AAlpha: Single): Double;
begin
  Result := FFarPlane.OffsetsAt(AAlpha)[fmCity] + FLevel.FarPlane.ScreenWidth / 2;
end;

// The titles' eye over the far plane between the ticks: how far along the
// strip it has flown from where the world stands. Not flying outside the
// flight
function TMoonGame.FlightEye(AAlpha: Single): TFarPlaneEye;
begin
  Result := Default(TFarPlaneEye);
  if not FTitles.Flying then
    Exit;
  var Stand := FlightStand(AAlpha);
  var Eye := FTitles.EyeAt(AAlpha, Stand);
  Result.Flying := True;
  Result.Ride := Eye.Along - Stand;
  Result.Lift := Eye.Lift;
  Result.Push := Eye.Push;
  Result.Seconds := FTitles.FlightSeconds(AAlpha);
  Result.SignSince := FTitles.SignSince(AAlpha);
end;

// The far plane's offsets between the ticks, as the titles' eye has them
function TMoonGame.EyeOffsets(AAlpha: Single): TFarPlaneOffsets;
begin
  Result := FFarPlane.OffsetsAt(AAlpha);
  var Eye := FlightEye(AAlpha);
  if Eye.Flying then
    Result := FLevel.FarPlane.Ridden(Result, Eye.Ride);
end;

// The rows over the figures are lit as the figures are; in the frame of
// the blow there are only black shapes
function TMoonGame.MarksLight(AAlpha: Single): Single;
begin
  if (FDiscPainter <> nil) and FDiscPainter.BlowShows(AAlpha) then
    Exit(0);
  Result := 1 - FUpheaval.GloomAt(AAlpha);
end;

// Cursor and HUD are glass over the world: they stand while it shakes
procedure TMoonGame.DrawHud(AAlpha: Double);
begin
  // Over the world, under the HUD
  FOrbs.DrawGlass(FDynamics.Canvas, AAlpha);
  FScenes.DrawShade(FRenderer);
  FMarks.Draw(FHero, FField, FShake.Offset(scHero),
    FShake.Offset(scMonsters), MarksLight(AAlpha));
  FMarks.DrawRam(FRam, FShake.Offset(scWorld), AAlpha);
  var HeroShake := FShake.Offset(scHero);
  var HintAt: TSdlFPoint;
  HintAt.X := FHero.X + HeroSize / 2 + HeroShake.X;
  HintAt.Y := FHero.Y - HeroSize + HeroShake.Y + HeroLiftAt(AAlpha);
  FThrowPainter.DrawHint(HintAt, FHeartbeat.Pulse(AAlpha), AAlpha);
  FSprites.Origin := NoShake;
  FHero.DrawCrosshair(FSprites, CrosshairFrame);
  // The picture the titles stand on is clear of the panels
  if not FLanding.HandedOver then
    DrawPanels(AAlpha);
  FMessages.Draw(AAlpha);
  // Topmost: the ceremony outranks the news
  FHenshin.DrawCountdown(FFont, AAlpha);
end;

// The panels of the HUD in the corners and along the top, glass over the
// world
procedure TMoonGame.DrawPanels(AAlpha: Single);
begin
  FVitals.Draw;
  FHullBar.Draw(FHullLives.Bar(AAlpha));
  FHullBar.Draw(FBossBar.Bar(AAlpha));
  FEnergyGauge.Draw(AAlpha, FHeartbeat.Pulse(AAlpha), FEclipse.Fade(AAlpha));
  // Over the gauge: the orbs go into it
  FOrbs.DrawFeed(FDynamics.Canvas, NoShake, AAlpha);
  FCharge.Draw;
  FGoRight.Draw(AAlpha);
end;

// On the screen of a chase the far plane stands for the backdrop: the
// backdrop rides in it
procedure TMoonGame.DrawBackdrop(AAlpha: Single);
begin
  if not FLevel.HasBackdrops then
  begin
    ClearFrameBlack;
    Exit;
  end;
  if FHero.Screen = FLevel.FarPlane.Screen then
    FFarPlanePainter.Draw(FFarPlane.OffsetsAt(AAlpha), FlightEye(AAlpha),
      FFarPlane.Clock, FFarPlane.ClockAt(AAlpha), FTiles.Backdrop(FHero.Screen))
  else
    FTiles.DrawBackground(FHero.Screen);
end;

// In front of the far ledge, behind the shuttle and the play layer; they
// stand while the world shakes, as the far plane does
procedure TMoonGame.DrawFangs(AAlpha: Single);
begin
  if FHero.Screen = FLevel.FarPlane.Screen then
    FFangPainter.Draw(EyeOffsets(AAlpha), FlightEye(AAlpha));
end;

// The far ledge stands on the backdrop, so on the screen of a chase it
// rides with the backdrop's layer
function TMoonGame.SkyOrigin(AAlpha: Single): TSdlFPoint;
begin
  Result.X := 0;
  Result.Y := 0;
  if FHero.Screen = FLevel.FarPlane.Screen then
    Result.X := -FFarPlane.OffsetsAt(AAlpha)[fmTunnel];
end;

// What a haze bends: the screen's backdrop as it stands. The far plane of a
// chase is no single picture, so there a haze bends nothing
function TMoonGame.HazeBackdrop(AScreen: Integer): TBackdropView;
begin
  if AScreen = FLevel.FarPlane.Screen then
    Exit(Default(TBackdropView));
  Result := FTiles.Backdrop(AScreen);
end;

// The first key hurries the story out, the next one starts the level
procedure TMoonGame.AdvanceBriefing;
begin
  if FBriefing.Done then
    StartPlaying
  else
    FBriefing.Finish;
end;

// ---------------------------------------------------------------------------
// THE DEBUG KEYBOARD - everything below is compiled out unless DEBUGKEYS
// is on in Moon2D.inc. The five entry points keep their signatures in
// every build so that Update, Render and HandleKey read the same either
// way; only the bodies vanish.
// ---------------------------------------------------------------------------

// The tile inspector (T): the window caption reports what sits under the
// cursor. The fps updater overwrites it once a second - live with it.
procedure TMoonGame.UpdateInspectorCaption;
begin
{$IFDEF DEBUGKEYS}
  if not (FInspect and Assigned(FWindow)) then
    Exit;
  var Col := FMouseGX div TileSize;
  var Row := FMouseGY div TileSize;
  var Tile := FLevel.TileAt(FHero.Screen, Col, Row);
  var Name := 'empty';
  if Tile <> EmptyTile then
    Name := FLevel.TilePalette[Tile - 1];
  SDL_SetWindowTitle(FWindow, PAnsiChar(SdlText(Format(
    'scr %d cell %d,%d tile %d = %s',
    [FHero.Screen, Col, Row, Tile, Name]))));
{$ENDIF}
end;

// The raw font atlas (F), drawn over everything: the orientation check
// that caught the 90-degrees-clockwise atlas of 2008.
procedure TMoonGame.DrawAtlasOverlay;
begin
{$IFDEF DEBUGKEYS}
  if FShowAtlas then
    FFont.DrawAtlas((FrameWidth - FrameHeight) div 2, 0, FrameHeight);
{$ENDIF}
end;

{$IFDEF DEBUGKEYS}
procedure TMoonGame.NudgeCrosshair(ADX, ADY: Integer);
begin
  FHero.CrossDX := FHero.CrossDX + ADX;
  FHero.CrossDY := FHero.CrossDY + ADY;
  SDL_SetWindowTitle(FWindow, PAnsiChar(SdlText(Format(
    'crosshair offset: DX=%d DY=%d  (report these two numbers)',
    [FHero.CrossDX, FHero.CrossDY]))));
end;

// The weapon-4 muzzle tuner: same workflow as the crosshair one - the
// FPS updater will fight over the caption once a second, live with it
procedure TMoonGame.NudgeMinigunMuzzle(ADX, ADY, ADLen: Integer);
begin
  FHero.NudgeMinigun(ADX, ADY, ADLen);
  SDL_SetWindowTitle(FWindow, PAnsiChar(SdlText(Format(
    'minigun: baseX=%.0f baseY=%.0f len=%.0f  (report these three)',
    [FHero.MinigunBaseX, FHero.MinigunBaseY, FHero.MinigunMuzzleLen]))));
end;

// PgUp/PgDn debug browse. The 2008 debug jump (F1, 1144-1145) wrote the
// checkpoint too - without it a death on the browsed screen respawns
// into coordinates borrowed from the screen left behind; ArriveOnScreen
// covers that and the rest of the door ritual.
procedure TMoonGame.DebugBrowseScreen(ADelta: Integer);
begin
  DebugShowScreen(FHero.Screen + ADelta);
end;

procedure TMoonGame.DebugShowScreen(AScreen: Integer);
begin
  if (AScreen < 1) or (AScreen > FLevel.ScreenCount) then
    Exit;
  FHero.Screen := AScreen;
  FHero.SetY(FHero.Y); // settles or falls, as any teleport
  ArriveOnScreen;
end;

// End, a press to the next stop past where the hero is: the false ending
// of level 2, the start of the Ram's fight, the moment right before the
// henshin, aboard the barge in the air phase, aboard at the door of point C,
// the hull's end. Past it, a press is the door of point C again: the end is
// there to be played over.
procedure TMoonGame.DebugJumpToWork;
begin
  case DebugNextStop of
    dsTrialEnd:
      DebugJumpToTrialEnd;
    dsRam:
      DebugJumpToRam;
    dsPastBunker:
      DebugJumpPastBunker;
    dsAboard:
      DebugJumpAboard;
    dsAirDoor:
      DebugJumpToAirDoor;
    dsHullEnd:
      DebugJumpToHullEnd;
  end;
end;

// The first stop the hero has not reached yet, read off the game as it
// stands: away from level 2 or before the trial is won - its end
function TMoonGame.DebugNextStop: TDebugStop;
begin
  var OnWorkLevel := SameText(FLevelFile, Format(LevelFilePattern, [WorkLevel]));
  if not OnWorkLevel then
    Exit(dsTrialEnd);
  if FLanding.Running then
    Exit(dsAirDoor);
  if FPastAirDoor then
    Exit(dsHullEnd);
  if FPastLauncher then
    Exit(dsAirDoor);
  if FPastBunker then
    Exit(dsAboard);
  if FHero.Screen >= RamScreen then
    Exit(dsPastBunker);
  var PastTrial := (FHero.Screen > TrialScreen) or
    ((FHero.Screen = TrialScreen) and FTrialDone);
  if PastTrial then
    Result := dsRam
  else
    Result := dsTrialEnd;
end;

// Level 2, and nothing of the finale under way: the trial stopped, the
// Ram's whole entrance to come, the chase not begun
procedure TMoonGame.DebugLoadWorkLevel;
begin
  var LevelFile := Format(LevelFilePattern, [WorkLevel]);
  if not SameText(LevelFile, FLevelFile) then
  begin
    LoadLevel(LevelFile);
    if FState = gsIntro then
      StartPlaying;
  end;

  FTrial.Stop;
  StopVictoryTrack;
  FRam.Reset;
  FPastBunker := False;
  FPastLauncher := False;
  FPastAirDoor := False;
  FEnergyGauge.Dock;
  FWrecks.Clear;
  FCapsules.Clear;
  FShells.Clear;
  FStoneTank.Clear;
  FHeartbeat.Stop;
  ClearEclipse;
  FBelt.Clear;
  ClearPier;
  FFarPlane.Clear;
  FFangs.Clear(RollDiceSeed);
  FDrift.Clear(RollDiceSeed);
  StopRamRumble;
end;

// The hero stands on the screen of the gravel trial the moment it is won:
// the victory track, the tunnel music coming in under its end, the arrow,
// and the whole way on from there. The trial itself is skipped: its
// trigger counts as fired, its track as played.
procedure TMoonGame.DebugJumpToTrialEnd;
begin
  DebugLoadWorkLevel;
  DebugSpendTriggers(TrialScreen);
  DebugShowScreen(TrialScreen);
  FHero.SetScreenX(FCheckpointX);
  FHero.SetY(FCheckpointY);
  FDirector.ReArm(TrialScreen);
  CelebrateBreakthrough;
end;

// The hero comes into the Ram's arena as from the tunnel, the Duplet in
// his hands and whole, as a death in the fight brings him back: the whole
// entrance and the fight from its first head
procedure TMoonGame.DebugJumpToRam;
begin
  DebugLoadWorkLevel;
  DebugShowScreen(RamScreen);
  FHero.SetScreenX(FCheckpointX);
  FHero.SetY(FCheckpointY);
  var Gun := FMonsters.Find(DupletPickupId).PickupEffect;
  FHero.ApplyWeaponPickup(Gun.WeaponType, Gun.FireCooldown, Gun.BulletSpeed,
    Gun.BulletGravity);
  FHeroHealth := RamRestartHealth;
  FDirector.ReArm(RamScreen);
end;

// The moment right before the henshin, as a death past the bunker brings
// it back
procedure TMoonGame.DebugJumpPastBunker;
begin
  DebugJumpToRam;
  FPastBunker := True;
  RestartLevel;
end;

// Aboard the barge in the air phase, as a death past the launcher brings
// it back
procedure TMoonGame.DebugJumpAboard;
begin
  DebugJumpToRam;
  FPastBunker := True;
  FPastLauncher := True;
  RestartLevel;
end;

// Aboard at the door of point C, as a death past it brings it back: the
// stop comes only aboard, so the death's own restart is the jump
procedure TMoonGame.DebugJumpToAirDoor;
begin
  FPastAirDoor := True;
  RestartLevel;
end;

// The far plane ridden on at the flight's pace to where a fight
// DebugFightSeconds long leaves it: the farm's dome in, the sun behind
// it. One that has flown as long already stays where it is
procedure TMoonGame.DebugRideToFightEnd;
begin
  // A plane that is not there keeps no clock to ride by
  if not FLevel.FarPlane.Present then
    Exit;
  var PointB := TFarPlane.Create(FLevel.FarPlane);
  try
    PointB.RideToEmblem;
    var FightEnd := PointB.Clock + DebugFightSeconds * FarPlaneTicksPerSecond;
    while FFarPlane.Clock < FightEnd do
    begin
      FFarPlane.Tick(BeltFlight / BeltCruise);
      FFangs.Tick(FFarPlane.Offsets[fmFangs]);
    end;
  finally
    PointB.Free;
  end;
end;

// The hull's end as a whole fight comes to it: the far plane where the
// fight's end finds it, the hull's last life taken - the crack, the burst
// and the end track follow by themselves. Aboard only: the lives are armed
// a tick after the stop before this one
procedure TMoonGame.DebugJumpToHullEnd;
begin
  if FHero.Dead or not FHullLives.Armed then
    Exit;
  DebugRideToFightEnd;
  FHullLives.Resume(1);
  WoundHull;
end;

// The titles' clock and their track on to a breath before the next cue;
// past the last, nothing
procedure TMoonGame.DebugNextTitlesCue;
const
  LeadSeconds = 2.0;
begin
  if not FTitles.Running then
    Exit;
  var Cue := FTitles.CueAfter(FTitles.Seconds + LeadSeconds);
  if Cue < 0 then
    Exit;
  FTitles.JumpTo(Cue - LeadSeconds);
  FAudio.SeekMusic(Cue - LeadSeconds);
end;

// The hull's lives down to the next door of the ladder past where they
// are - a rung, then the finisher's stretch; past the last, nothing
procedure TMoonGame.DebugHullToNextDoor;
begin
  // Past the last door: down to the last life, and that one too - the
  // hull's end with no window to wait for
  if OnFinisherStretch(HullSpent) then
  begin
    if FHullLives.Lives > 1 then
      FHullLives.Resume(1)
    else
      WoundHull;
    Exit;
  end;
  var Doors: TArray<Single> := nil;
  for var Tier := Low(AirTierSpent) to High(AirTierSpent) do
    Doors := Doors + [AirTierSpent[Tier]];
  Doors := Doors + [FinisherSpent];
  for var Door in Doors do
  begin
    if HullSpent >= Door then
      Continue;
    while HullSpent < Door do
      if not FHullLives.Wound then
        Exit;
    Exit;
  end;
end;

// The triggers of AScreen count as fired, and their track as changed to:
// the arrival fires none of them, and a restart plays what a hero who
// walked in would have heard
procedure TMoonGame.DebugSpendTriggers(AScreen: Integer);

  procedure Spend(AIndex, ATriggerScreen: Integer;
    AGrades: TDifficultyGrades; const ATriggers: TEntityTriggers);
  begin
    if (ATriggerScreen <> AScreen) or not (FDifficulty in AGrades) then
      Exit;
    FTriggerFired[AIndex] := True;
    ChangeMusic(ATriggers.ChangeMusic);
  end;

begin
  for var i := 0 to High(FLevel.Entities) do
    Spend(i, FLevel.Entities[i].Screen, FLevel.Entities[i].Grades,
      FLevel.Entities[i].Triggers);
  for var i := 0 to High(FLevel.ScreenTriggers) do
    Spend(Length(FLevel.Entities) + i, FLevel.ScreenTriggers[i].Screen,
      FLevel.ScreenTriggers[i].Grades, FLevel.ScreenTriggers[i].Triggers);
end;

// N: the three ways to filter a redrawn font, compared live on the
// same screen. The 2008 atlas ignores it - it is nearest in every mode.
procedure TMoonGame.CycleFontFiltering;
const
  FilteringNames: array[TFontFiltering] of string = ('linear', 'nearest',
    'linear small, nearest large');
begin
  if FFont.Filtering = High(TFontFiltering) then
    FFont.Filtering := Low(TFontFiltering)
  else
    FFont.Filtering := Succ(FFont.Filtering);
  SDL_SetWindowTitle(FWindow, PAnsiChar(SdlText(
    'font: ' + FilteringNames[FFont.Filtering])));
end;

// Offscreen, an art pixel to a picture pixel - the window's size stays
// out of the picture. Returns how many screens reached a file.
function TMoonGame.SaveScreenPictures(const ADir: string): Integer;
const
  ScreenFilePattern = 'screen%.2d.png';
begin
  Result := 0;
  var PictureWidth := FLevel.GridWidth * TileArtSize;
  var PictureHeight := FLevel.GridHeight * TileArtSize;
  var Target := SDL_CreateTexture(FRenderer, SdlPixelFormatAbgr8888,
    SdlTextureAccessTarget, PictureWidth, PictureHeight);
  if Target = nil then
    Exit;
  try
    if SDL_SetRenderTarget(FRenderer, Target) <> 0 then
      Exit;
    // A target switch resets the logical size to the texture's own; the
    // switch back restores the frame's
    SDL_RenderSetLogicalSize(FRenderer, FLevel.GridWidth * TileSize,
      FLevel.GridHeight * TileSize);
    // Alpha 0: the picture is empty wherever no tile stands
    SDL_SetRenderDrawColor(FRenderer, 0, 0, 0, 0);
    FSprites.Origin := NoShake;

    for var Screen := 1 to FLevel.ScreenCount do
    begin
      SDL_RenderClear(FRenderer);
      FTiles.DrawTiles(Screen);

      var FileName := TPath.Combine(ADir,
        Format(ScreenFilePattern, [Screen]));
      if SaveTargetAsPng(FRenderer, PictureWidth, PictureHeight,
        FileName) then
        Inc(Result);
    end;
  finally
    SDL_SetRenderTarget(FRenderer, nil);
    SDL_DestroyTexture(Target);
  end;
end;

// P: the source pictures for repainting the level's art outside the game
procedure TMoonGame.DumpLevelScreens;
const
  DumpDir = 'dump';
begin
  var Dir := TPath.GetFullPath(TPath.Combine(DumpDir, FLevel.Id));
  ForceDirectories(Dir);

  var SavedCount := SaveScreenPictures(Dir);
  var Tally := Format('dumped %d of %d screens',
    [SavedCount, FLevel.ScreenCount]);
  // Fullscreen has no caption to read the report in
  FMessages.AddTicker(Tally, TickerNoticeTicks);

  var Report := Tally + ' to ' + Dir;
  if SavedCount < FLevel.ScreenCount then
    Report := Report + ': ' + SdlErrorText;
  SDL_SetWindowTitle(FWindow, PAnsiChar(SdlText(Report)));
end;

// R: the pad group of the hero's screen flies to a new formation, every
// pad at once; the pad under the hero stays in front. Once the last pad
// has landed.
procedure TMoonGame.DebugRebuildPads;
begin
  for var Group in FLevel.PadGroups do
    if Group.Screen = FHero.Screen then
      FPads.RequestRebuild(Group.Tag, HeroRides, nil, nil);
end;

// Y: the pad group of the hero's screen flies back to where the level
// file puts it, every pad at once
procedure TMoonGame.DebugRestorePads;
begin
  for var Group in FLevel.PadGroups do
    if Group.Screen = FHero.Screen then
      FPads.RequestRestore(Group.Tag, HeroRides, nil, CalmPace);
end;

// Q: the frame drawn in about the crosshair, dropped and struck, with the
// stages of the disc's death - too far to tune against
procedure TMoonGame.DebugUpheave;
const
  Plan: TUpheavalPlan = (Gather: 1.75; Hold: 0.4; Fall: 0.27; Dark: 0.44);
begin
  var Heart: TSdlFPoint;
  Heart.X := FMouseGX;
  Heart.Y := FMouseGY;
  FUpheaval.Start(Heart, Plan);
end;

// Q: the disc of the hero's screen struck down where it is, to see its
// rage without the fight, and again to see its death; with none there, the
// frame bent alone
procedure TMoonGame.DebugKillDisc;
begin
  for var Monster in FField.Monsters do
    if (Monster.Screen = FHero.Screen) and (Monster.Life = mlAlive) and
      Monster.Def.Boss.DeathScene then
    begin
      if Monster.Transforms then
        Exit;
      if Monster.Def.Boss.RageScene and not Monster.Enraged then
      begin
        Monster.StrikeDownFirstRow;
        Exit;
      end;
      Monster.Smite(FMonsterBullets);
      BeginDiscDeath(Monster);
      Exit;
    end;
  if not FDiscScene.Running then
    DebugUpheave;
end;
{$ENDIF} // DEBUGKEYS

// Z: where the titles' flight is, in the corner of the frame it is judged
// on - the flight's second, the track's own place, the place of the city's
// strip under the eye, its lift and push; under it the frame's bank and
// pitch. The track's place less the flight's cue against the flight's
// second is how far the clock has gone from the track
procedure TMoonGame.DrawFlightReadout(AAlpha: Double);
begin
{$IFDEF DEBUGKEYS}
  if not FShowFlight or not FTitles.Flying then
    Exit;
  var Eye := FlightEye(AAlpha);
  var Along: Double := EyeOffsets(AAlpha)[fmCity] + FLevel.FarPlane.ScreenWidth / 2;
  FFont.DrawSmall(Format('flight %.2f  track %.2f  eye %.0f  lift %.1f  push %.1f',
    [FTitles.FlightSeconds(AAlpha), FAudio.MusicSeconds, Along, Eye.Lift, Eye.Push]),
    FlightReadoutLeft, FlightReadoutTop);
  var Path := FTitles.EyeAt(AAlpha, FlightStand(AAlpha));
  FFont.DrawSmall(Format('bank %.1f  pitch %.1f', [Path.Bank, Path.Pitch]),
    FlightReadoutLeft, FlightReadoutTop + FlightReadoutStep);
{$ENDIF}
end;

// The menu-state debug keys: the two trailer frames. True = consumed.
function TMoonGame.HandleDebugMenuKey(AScancode: Integer): Boolean;
begin
  Result := False;
{$IFDEF DEBUGKEYS}
  case AScancode of
    ScancodeV:
      FMenu.ShowShowcase(skLogo);
    ScancodeB:
      FMenu.ShowShowcase(skSky);
    ScancodeN:
      CycleFontFiltering;
  else
    Exit;
  end;
  Result := True;
{$ENDIF}
end;

// The in-game debug keys. True = consumed, so HandleKey bows out before
// it reaches the real bindings.
function TMoonGame.HandleDebugKey(AScancode: Integer): Boolean;
begin
  Result := False;
{$IFDEF DEBUGKEYS}
  // The titles' flight is watched, not played: of the debug keyboard it
  // leaves the readout, the way on to the next cue and the way back to the
  // end's start; the last screen leaves the way on alone
  if (FState = gsFinale) and not (AScancode in [ScancodeX, ScancodeZ, ScancodeEnd]) then
    Exit;
  if (FState = gsEnding) and (AScancode <> ScancodeX) then
    Exit;
  case AScancode of
    ScancodeT:
      FInspect := not FInspect;
    ScancodeF:
      FShowAtlas := not FShowAtlas;
    ScancodeN:
      CycleFontFiltering;
    ScancodeG:
      // The roulette hands the aura out once in four rewards - too
      // rare to tune against. Straight onto the hero, slot untouched.
      CastAura;
    ScancodeH:
      FOrbs.PourRain;
    ScancodeI:
      // A long fight replayed from its start costs lives to tune against
      CureHero;
    ScancodeB:
      // A reward takes 50 points - too many kills to tune the rewards
      // against. The roulette spins on the next tick, as the kills had
      // paid for it
      Inc(FScore, BonusCost);
    ScancodeO:
      // Three heads of the Ram stand between the start and the chase - too
      // far to tune against
      if FRam.Head <> rhNone then
      begin
        FRam.WoundThird;
        FStoneTank.Wound(1 / 3);
      end
      // Aloft the ladder's rungs follow the hull's lives - down to the
      // next door at once
      else if FHullLives.Armed then
        DebugHullToNextDoor;
    ScancodeJ:
      // The boss gives the ceremony once a fight, at two thirds of his
      // lives - too far to tune against
      FHenshin.Start;
    ScancodeK:
      // The ring and its mercy, as the boss's death gives them, with
      // no suit to take off - too far to tune against
      begin
        FOrbs.ShedSuit;
        GrantMercy(IceRiteScore.ShedTicks);
      end;
    ScancodeL:
      // The burst as the ceremony gives it, with no rite before it and no
      // suit after - too far to tune against
      FOrbs.StartBurst(IceBurstLook);
    ScancodeU:
      // The moon form's burst: no form wears it yet
      FOrbs.StartBurst(MoonBurstLook);
    ScancodeM:
      // Trailer capture: silence the score, keep the gunshots -
      // the footage gets its music in the edit, not in the engine
      FAudio.ToggleMusicMuted;
    ScancodeP:
      DumpLevelScreens;
    ScancodeR:
      DebugRebuildPads;
    ScancodeY:
      DebugRestorePads;
    ScancodeQ:
      DebugKillDisc;
    ScancodeX:
      // Two minutes of the titles pass before their flight - too long to
      // tune against
      DebugNextTitlesCue;
    ScancodeZ:
      FShowFlight := not FShowFlight;
    // Weapon-4 muzzle tuner on the arrow cluster - the keys a hand
    // reaches for first: 4/6 = X, 8/2 = Y (8 lifts, 2 lowers),
    // plus/minus = barrel length; values land in the window caption
    ScancodeKp4:
      NudgeMinigunMuzzle(-1, 0, 0);
    ScancodeKp6:
      NudgeMinigunMuzzle(1, 0, 0);
    ScancodeKp8:
      NudgeMinigunMuzzle(0, -1, 0);
    ScancodeKp2:
      NudgeMinigunMuzzle(0, 1, 0);
    ScancodeKpMinus:
      NudgeMinigunMuzzle(0, 0, -1);
    ScancodeKpPlus:
      NudgeMinigunMuzzle(0, 0, 1);
    // The crosshair calibrator is DONE (values confirmed by the macro
    // photo and baked into Create) - it retires to the corner cluster,
    // kept for the day a new monitor disagrees
    ScancodeKp7:
      NudgeCrosshair(-1, 0);
    ScancodeKp9:
      NudgeCrosshair(1, 0);
    ScancodeKp3:
      NudgeCrosshair(0, -1);
    ScancodeKp1:
      NudgeCrosshair(0, 1);
    ScancodePageDown:
      DebugBrowseScreen(1);
    ScancodePageUp:
      DebugBrowseScreen(-1);
    ScancodeEnd:
      begin
        // Out of the flight the hero is his own again, under his moon
        if FState = gsFinale then
          FState := gsPlaying;
        FMenu.ShowMoon;
        DebugJumpToWork;
      end;
  else
    Exit;
  end;
  Result := True;
{$ENDIF}
end;

// The smart cursor: green over a healthy enemy, yellow when it is
// wounded, red when one more shot should do - thresholds verbatim.
function TMoonGame.CrosshairFrame: Integer;
begin
  Result := 1;
  for var Monster in FField.Monsters do
  begin
    if (Monster.Screen <> FHero.Screen) or (Monster.Life <> mlAlive) then
      Continue;
    // Verbatim hover of 2008: the cursor Y is shifted +32 before the
    // downward box test - i.e. the check lands on the VISIBLE body
    if (FMouseGX <= Monster.X) or (FMouseGX >= Monster.X + SpriteSize) or
       (FMouseGY + SpriteSize <= Monster.Y) or
       (FMouseGY + SpriteSize >= Monster.Y + SpriteSize) then
      Continue;

    case Monster.HealthTier of
      htHale: Exit(2);
      htWounded: Exit(3);
    else
      Exit(4);
    end;
  end;
end;

procedure TMoonGame.HandleKey(AScancode: Integer; AAction: TKeyAction;
  AIsRepeat: Boolean);
begin
  if AIsRepeat then
  begin
    // Held in the menu, Backspace erases on and the arrows run the list
    if FState = gsMenu then
      ApplyMenuResult(FMenu.Key(AScancode));
    Exit;
  end;

  // Alt+Enter (or Ctrl+Enter) toggles fullscreen anywhere - menu, story,
  // battle. Bare modifiers are tracked, not acted on.
  if AScancode in [SdlScancodeLCtrl, SdlScancodeRCtrl] then
  begin
    FHeldCtrl := AAction = kaDown;
    Exit; // a bare modifier is not 'any key' for the story screen
  end;
  if AScancode in [SdlScancodeLAlt, SdlScancodeRAlt] then
  begin
    FHeldAlt := AAction = kaDown;
    Exit;
  end;
  if (AScancode = SdlScancodeReturn) and (AAction = kaDown) and
     (FHeldAlt or FHeldCtrl) then
  begin
    ToggleFullscreen;
    Exit;
  end;

  // Mouse only by design: no key leaves the last screen
  if FState = gsEnding then
  begin
    if AAction = kaDown then
      HandleDebugKey(AScancode);
    Exit;
  end;

  // The titles' flight is not his to steer or to leave: Escape too
  if FState = gsFinale then
  begin
    if AAction = kaDown then
      HandleDebugKey(AScancode);
    Exit;
  end;

  if FState = gsMenu then
  begin
    // Any key ends a showcase; bare Alt/Ctrl exited above as modifiers
    if FMenu.ShowcaseActive then
    begin
      if AAction = kaDown then
        FMenu.EndShowcase;
      Exit;
    end;
    if AAction <> kaDown then
      Exit;
    // A name being typed takes every letter, the debug ones too
    if not FMenu.TakesText and HandleDebugMenuKey(AScancode) then
      Exit;
    // Escape steps back from a sub-screen; on the main screen it
    // resumes a running game (idle Escape at boot does nothing)
    if AScancode = SdlScancodeEscape then
    begin
      if not FMenu.HandleEscape and FLevelLoaded then
        ResumeGame;
      Exit;
    end;
    ApplyMenuResult(FMenu.Key(AScancode));
    Exit;
  end;

  // The story screen: Escape backs out to the menu, anything else
  // finishes the typing, then starts the game (2008 had no way back -
  // deviation logged)
  if (FState = gsIntro) and (AAction = kaDown) then
  begin
    if AScancode = SdlScancodeEscape then
      OpenMenu
    else
      AdvanceBriefing;
    Exit;
  end;

  if AAction = kaDown then
  begin
    if HandleDebugKey(AScancode) then
      Exit;
    case AScancode of
      SdlScancodeEscape:
        OpenMenu; // 2008: VK_ESCAPE raised the menu, never quit outright
      SdlScancodeLeft, ScancodeA:
        FHeldLeft := True;
      SdlScancodeRight, ScancodeD:
        FHeldRight := True;
      SdlScancodeSpace, ScancodeW, SdlScancodeUp:
        FHeldJump := True;
      ScancodeS, SdlScancodeDown:
        FHeldDown := True;
    end;
  end
  else
    case AScancode of
      SdlScancodeLeft, ScancodeA:
        FHeldLeft := False;
      SdlScancodeRight, ScancodeD:
        FHeldRight := False;
      SdlScancodeSpace, ScancodeW, SdlScancodeUp:
        FHeldJump := False;
      ScancodeS, SdlScancodeDown:
        FHeldDown := False;
    end;
end;

procedure TMoonGame.HandleTextInput(const AText: string);
begin
  if FState = gsMenu then
    FMenu.TextInput(AText);
end;

procedure TMoonGame.HandleMouseButton(AButton: Integer; ADown: Boolean);
begin
  if FState = gsMenu then
  begin
    if (AButton = 1) and ADown then
      ApplyMenuResult(FMenu.Click);
    Exit;
  end;

  if FState = gsEnding then
  begin
    if (AButton = 1) and ADown then
      HandleEndingClick;
    Exit;
  end;

  if FState = gsIntro then
  begin
    if ADown then
      AdvanceBriefing;
    Exit; // the click that closed the story must not fire the weapon
  end;

  if FState = gsFinale then
    Exit;

  if AButton = 1 then // left
    FHeldFire := ADown;
  if (AButton = 3) and ADown then // right: spend the bonus slot
    FBonusActivateQueued := True;
end;

procedure TMoonGame.HandleMouseWheel(ANotches: Integer);
begin
  if FState = gsMenu then
    ApplyMenuResult(FMenu.Wheel(ANotches));
end;

procedure TMoonGame.HandleMouseMove(AX, AY: Integer);
begin
  // Logical size = game units, no conversion needed
  FMouseGX := AX;
  FMouseGY := AY;
  FMenu.MouseMove(AX, AY);
  // In the titles' flight his arm stays where he left it
  if FState = gsFinale then
    Exit;
  if Assigned(FHero) then // no hero exists until the first level loads
    FHero.SetMouse(AX, AY);
end;

end.
