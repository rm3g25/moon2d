{
  Monsters - monsters, ported from monst.pas (2008 release) onto the
  data-driven definitions of Monsters.Defs. The fourteen 'if typ =' string
  ladders of the original became dispatch over two enums:

    Movement.Kind: mkPatrol (turns at walls AND ledges - CanIGoLeft1),
      mkPatrolNoEdgeCheck (walls only - CanIGoLeft2), mkChaseHero
      (Vinter follows the hero's X), mkStatic, mkBossFly (the lap of
      Monsters.Pilot).

    Attack.Pattern: apStraightSingle (+ the tank's 5-bullet cross),
      apAimedSingle (boss arccos aim), apAimedDouble (+16 offset),
      apRainVolley (7 bullets straight down, 4 units apart, a row about
      the muzzle of a hull).

  A sentry (Attack.Sentry, a 2026 addition) sleeps until the hero stands in
  the strip under it: its fire count is held at the start and the eye of
  its hull goes dark.

  Deaths: a dying monster keeps sliding at Shag/3 and plays frames
  9..16 (CurrentSprite + 8*DeathType); a dead one lies as frame 16.
  Barrels, tanks, platforms and mounts blow up: the game sends a wave
  out of the dead body that wounds monsters and the hero alike
  (Game.Blasts, the "blast" of monsters.json). 2008 fanned 360 bullets
  instead, half of them the hero's and half hostile.

  Weather (a 2026 addition, the "weather" of monsters.json - the sky
  barrel of the gravel trial) is a body that falls: it bursts on the tick it
  lands, on the grid's floor or a deck, and tells the game so (meBurst), so
  the game sends its blast out; the game bursts it on the hero too. One the
  pit takes is gone - dead, never drawn, never ticked - without a blast.

  A pickup is never drawn dying: the hero taking one (Collect) or anything
  else destroying one takes its body off the screen at once, and what the
  player sees of it is the game's own (Game.Uptake).

  A scene (Scenes.Director, a 2026 addition) may hold a body's fire - it
  walks on and does not shoot - and smite it: it dies where it stands,
  and nothing is paid for it. It may bring a body of its own, standing
  where it says and asleep - it neither walks nor shoots, its frame and
  the eye of its hull stay still, while a deck and gravity take it as
  ever - until the scene releases it. It may take a body away: gone, with
  no death and nothing left of it.

  Boss extras carried over: minion requests on a timer, HENSHIN at 2/3
  lives (turns the HERO into ice form), rage (speed x2, music change, a
  24x44 fragment wave), victory double-fan. The rage is longer and
  calmer than in 2008: it starts under 120 lives on the normal grade,
  not 80 on every grade - the mark grows with the difficulty as the
  lives do - and the gun fires no faster in it (2008: three times as
  fast).

  The boss's damage is capped (Monsters.Damage): in any second it loses
  no more lives than the cap says, so a barrel blown at its side cannot
  skip a stage of the fight. A capped blow still shoves it.

  A machine - a monster that explodes and moves: the tank, the flying
  platform - smokes and sparks once it is down to its last third, and
  shorts out in bolts that come harder with every life it loses (a 2026
  addition). The mount explodes and has a hull but does not move: it
  sparks and shorts out in that last third too, and does not smoke. An
  explosive prop - the barrel - vents a wisp of smoke all
  its life and a plume in that last third (a 2026 addition too).

  A pad (Levels.Pads, a 2026 addition) is floor the grid does not know:
  the floor half of the edge-aware oracles and the pull of gravity also
  ask for a deck under the feet, and a fall lands on a deck it came down
  onto. A walker's walls stay the grid's alone. A deck that travels takes
  whatever lies on it along - the dead too.

  The boss flies by Monsters.Pilot: the lap and, by the tactics the
  level's events set, the maneuvers off it (a 2026 addition). The aimed
  gun fires on the lap alone, and not while the lap is held: in a
  maneuver the disc fires its ports where it ponders, and nothing else.
  A ram ended in a wall and the prize a dodged one owes go out as events.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Monsters;
{$I ..\Moon2D.inc}

interface

uses
  System.SysUtils, System.IOUtils, System.Math,
  System.Generics.Collections,
  Sdl2.Core, Render.Sprites, Sprites.Sets, Game.Config, Game.Space, Levels.Defs,
  Levels.Dynamics, Levels.Tint, Monsters.Defs, Monsters.Disc, Monsters.Hull,
  Monsters.Pilot, Monsters.Damage, Bullets, Pads.World, Levels.Events;

type
  TMonsterAction = (maStand, maWalkLeft, maWalkRight, maFalling, maFlying);

  TMonsterLife = (mlAlive, mlDying, mlDead);

  // Requests a monster cannot fulfil itself ('MessageToMain' of 2008);
  // the game loop drains these each tick.
  // meBurst follows the meDied of a body that burst by itself: no blow
  // killed it, so the game has its blast to send out
  // meBossBreaks: the first row of lives is gone, and the scene of the
  // rage is to start
  TMonsterEvent = (meNone, meBossWantsMinion, meHenshin, meBossBreaks,
    meBossRage, meLevelComplete, meDied, meBossCrashed, meBossOwesPrize, meBurst);

  // Thirds of full health, the crosshair's language
  TMonsterHealthTier = (htHale, htWounded, htCritical);

  // A boss that rages in a scene: whole and fighting; shot down to its
  // second row of lives; its shell off; its eye alight, gathering it
  TRageStage = (rsWhole, rsStruck, rsBare, rsGathering);

  // Where a body stands in the lane an event let it in on; lpNone for a
  // body no event let in
  TLanePhase = (lpNone, lpEntering, lpOnLane, lpLeaving, lpGone);

  TLaneRun = record
    Phase: TLanePhase;
    // Entering: where the body stops sliding and starts to patrol
    InsideX: Double;
  end;

  // A body's smoke: the look, the point where it leaves the left-facing
  // art, how thick it stands before the last third and in it (0..1), and
  // the ticks the change takes
  TBodySmoke = record
    Look: TSmokeLook;
    Tint: TColorTint;
    X, Y: Integer;
    Level, CriticalLevel: Single;
    RampTicks: Integer;
  end;

  TMonster = class
  private
    FDef: TMonsterDef;
    FAnim: TAnimSet;
    FX, FY: Double;
    FScreen: Integer;
    FTag: string; // the placement's tag, '' for most; the events read it
    FArtSet: string; // the stem of the sprite list the body was born with
    FDirection: Boolean; // True = right
    FAction: TMonsterAction;
    FLife: TMonsterLife;
    FLives: Integer;
    FLivesAll: Integer;
    FCurrentSprite: Double;
    FStep: Integer;          // 'Shag', with placement override applied
    FAgeTicks: Integer;      // ticks lived on the hero's screen: a picture's clock
    FAcceleration: Double;
    FTimeOfFire: Integer;
    FFireStart: Integer;
    FCanShoot: Boolean;
    FEnraged: Boolean;       // 'BeforeSpeedUp'
    // meHenshin is a one-shot; the event list drains every tick, so it
    // cannot remember what was already sent - this flag can
    FHenshinSent: Boolean;
    FRageStage: TRageStage;
    FGathered: Single; // 0..1 of the second row of lives
    FWhirl: Single; // the rim's speed while it transforms
    FTicksSinceHit: Integer; // NeverHit until the first hit
    FFireEveryTicks: Integer;
    FBossMinionTimer: Integer;
    FSecret: Boolean;
    FEvents: TList<TMonsterEvent>;
    FLevel: TLevel;
    FPads: TPadWorld;
    FHeroX, FHeroY: Integer;
    FSmoke: TSmoke; // machines and explosive props, nil for the rest
    FBodySmoke: TBodySmoke; // what FSmoke was made by
    FSparks: TSparks; // machines only, nil for the rest
    FShort: TLightning; // machines only, nil for the rest
    FWrecked: Boolean; // the smoke stands at its critical level, sparks fly, bolts strike
    FDisc: TDisc; // a disc monster only, nil for the rest
    FHull: THull; // a hull monster only, nil for the rest
    FHullX: Double; // where the hull stood when its wheels last turned
    FCarriedX: Double; // this tick, by a deck
    // Units a tick across that a body walked off a moving deck keeps while
    // it falls: the deck would catch it up again otherwise
    FFallDriftX: Double;
    FThrown: Integer; // units a throw has still to carry the body, signed
    FDamageWindow: TDamageWindow; // a monster with a damage cap only, nil for the rest
    FPilot: TPilot; // an mkBossFly monster only, nil for the rest
    FLivesBorn: Integer; // the disc's wear counts from here; rage resets FLivesAll
    FRageLives: Integer; // a boss goes into its rage below this
    FFired: Boolean; // this tick
    FAsleep: Boolean; // a sentry with no hero to watch
    FLane: TLaneRun; // a body an event let in only
    FLanded: Boolean; // this tick, out of a fall
    FGone: Boolean; // weather the pit took: no longer in the world
    FHeld: Boolean; // a scene holds its fire
    FDormant: Boolean; // a scene keeps it asleep

    function Solid(ACol, ARow: Integer): Boolean;
    function CellOfX(APixel: Integer): Integer;
    function CellOfY(APixel: Integer): Integer;
    // The floor under the feet in the cell ahead: the grid's, or a deck
    // spanning AX, the inset edge the oracle looks at
    function FloorAhead(ACol: Integer; AX: Double): Boolean;
    function StandsOnDeck: Boolean;
    // The deck the body is drawn standing on; nil in flight or for one that
    // does not fall
    function DrawnDeck: TPad;
    procedure FallIfUnsupported;
    procedure RideDeck;
    procedure CarryX(AWay: Double);
    function CanGoLeftEdgeAware: Boolean;   // CanIGoLeft1
    function CanGoRightEdgeAware: Boolean;  // CanIGoRight1
    function CanGoLeftWallOnly: Boolean;    // CanIGoLeft2
    function CanGoRightWallOnly: Boolean;   // CanIGoRight2
    function CanGoDown: Boolean;
    function ShoveBlocked(AStep: Integer): Boolean;
    procedure ShoveX(ADeltaX: Integer);
    procedure SlideThrown;
    function MuzzleSpot: TSdlFPoint;
    procedure FireAt(const ABullets: TBurst);
    procedure FirePorts(const ABullets: TBurst);
    function PilotBusy: Boolean;
    function PilotHoldsGun: Boolean;
    procedure AdvanceFrame;
    procedure PatrolStep(ACanLeft, ACanRight: Boolean);
    procedure MoveWalking;
    procedure MoveFalling;
    procedure EndWeather(const AEnemyBullets: TBurst);
    procedure MoveFlying;
    procedure MoveInLane;
    procedure SlideIn;
    procedure FlyAway;
    procedure EnrageTankIfLow;
    procedure ProcessBossThresholds(const AEnemyBullets: TBurst);
    procedure GoIntoRage(const AEnemyBullets: TBurst);
    procedure TickTransforming;
    function RowLives: Integer;
    procedure BeginDying(const AEnemyBullets: TBurst);
    function ThirdMark(AThirds: Integer): Integer;
    function FacesRight: Boolean;
    function BodyPoint(AArtX, AArtY: Integer;
      const AHullPoint: THullPoint): TSdlFPoint;
    function SpawnSeed: Cardinal;
    procedure CreateSmoke(const ABodySmoke: TBodySmoke);
    procedure CreateWreckSparks;
    procedure CreateWreckShort;
    function SolidUnderPoint(AX, AY: Single): Boolean;
    procedure WreckIfCritical;
    procedure TickSmoke;
    procedure DrawPicture(const ASprites: TSpriteRenderer;
      ATexture: PSdlTexture; AMirrored: Boolean; AAlpha: Single);
    procedure TickSparks;
    procedure TickShort;
    procedure TickDisc;
    procedure TickHull;
    function EyeTarget: TSdlFPoint;
    function ArtCenter: TSdlFPoint;
    function HullStand: THullStand;
    function Wear(AWearFull: Double): Single;
    function ShotCharge: Single;
    function FireStartOf(const APlacement: TEntityPlacement): Integer;
    function HeroInSentryStrip: Boolean;
    function SentrySleeps: Boolean;
    procedure SetDormant(AValue: Boolean);
  public
    // ADiscArt, AHullArt - the layers of a disc or a hull monster, nil for
    // the rest; the caller keeps them and APads alive longer than the
    // monster
    constructor Create(const ADef: TMonsterDef; const AAnim: TAnimSet;
      ADiscArt: TDiscArt; AHullArt: THullArt; const ALevel: TLevel;
      const APads: TPadWorld; const APlacement: TEntityPlacement;
      ALivesScale: Double);
    destructor Destroy; override;

    // One logic tick (33 Hz - the REAL rate of the 2008 20 ms timer).
    // AHeroX/AHeroY feed the chasers and aimers; enemy bullets go into
    // ABullets (the shared monster burst).
    procedure Tick(AHeroX, AHeroY: Integer; const ABullets: TBurst);
    // AAlpha in [0..1): how far toward the next tick - only the disc, and
    // the eye and the wheels of a hull, draw between ticks, the frames stay
    // on them
    procedure Draw(const ASprites: TSpriteRenderer; AAlpha: Single);
    procedure DrawSmoke(const ACanvas: TDynamicCanvas; AOrigin: TSdlPoint;
      AAlpha: Single);
    procedure DrawSparks(const ACanvas: TDynamicCanvas; AOrigin: TSdlPoint;
      AAlpha: Single);
    // Applies knockback through the wall oracle; queues the boss's fans
    // and events. A damage cap limits the lives a blow takes and nothing
    // else: a blow over the cap still shoves the body and trips the
    // thresholds.
    procedure TakeDamage(AKnockDx, ALosses: Integer;
      const AEnemyBullets: TBurst);
    // The hero has taken the pickup: it is gone at once, with no dying
    procedure Collect;
    // A body that bursts by itself - weather landing or falling on the
    // hero: dying at once, with meDied and meBurst. Nothing for one that
    // is not alive.
    procedure Burst(const AEnemyBullets: TBurst);
    // Struck down where it stands - a scene kills it: dying at once, with
    // meDied alone, and no blow for the game to pay for. Nothing for one
    // that is not alive.
    procedure Smite(const AEnemyBullets: TBurst);
    // Its death is a scene the game plays: from the last blow on it is
    // neither drawn nor dying on its own, till FinishScene
    function DiesInScene: Boolean;
    // The scene's blow has fallen: dead, and the level is won by it
    procedure FinishScene;
    // Between its two rows of lives: it hangs where it was struck, neither
    // fights nor is wounded, and the scene of the game tells it on
    function Transforms: Boolean;
    // The first row of lives gone at once, the second whole; the last blow
    // of the first row comes here
    procedure StrikeDownFirstRow;
    // The rim's speed meanwhile, 1 - as it flew at first
    procedure Whirl(ASpinScale: Single);
    procedure ShedShell;
    procedure WakeEye;
    // So much of the second row is back, 0..1
    procedure Gather(AShare: Single);
    // The shell is whole: the fan, and the rage
    procedure FinishTransforming(const AEnemyBullets: TBurst);
    // Out at the right edge, where a patrol turns, or below the screen
    function StrayedOut: Boolean;
    // The body is put at AX, AY as if just born there: falling, nothing
    // thrown
    procedure Reappear(AX, AY: Double);
    // The body stands at AX, AY - the left edge of its cell and its feet -
    // facing as told: nothing thrown, its wheels at rest
    procedure Stand(AX, AY: Double; AFacesRight: Boolean);
    // Gone from the world: dead, never drawn, never ticked, and no death
    // to tell
    procedure Vanish;
    // The road of a chase has slid AWay under it, below 0 to the left: it
    // goes with it - the road has no walls - or with the deck it stands on,
    // and once wholly past the left edge it is gone from the world. After
    // its Tick of the same tick, which tells what the deck carried
    procedure RideBelt(AWay: Double);
    // The deck under its feet; nil when it stands on none
    function DeckUnderFeet: TPad;
    // The side the body walks off to when it lands, as the dice pick
    procedure HeadRandomly;
    // The body comes in through the wall from the side of the screen and
    // patrols its row: a body an event lets in
    procedure EnterFrom(ASide: TLaneSide);
    // A body that came in leaves through the top. Not a death: no wreck, no
    // score, and it hurts and is shot no more
    procedure Depart;
    // On its way off the top since Depart: dead, and still drawn
    function Leaving: Boolean;
    // It came in along a lane an event let it in on
    function CameAlongLane: Boolean;
    // The picture is drawn turned over (2008 art faces left)
    function Mirrored: Boolean;
    function DrainEvent: TMonsterEvent;
    // A flying boss takes them up; the rest have no pilot to tell
    procedure SetTactics(ATactics: TPilotTactics);
    // The game has seen this body touch the hero
    procedure NoteHeroContact;
    // Asked on meBossCrashed, which only a piloted monster sends
    function LastCrash: TPilotCrash;
    // The lap of a flying boss (Monsters.Pilot); the rest fly no lap:
    // nothing to hold, never on one, none ahead
    procedure HoldLap(AHold: Boolean);
    function FliesLap: Boolean;
    function LapAhead(ATicks: Integer): TArray<TLapStep>;
    function HealthTier: TMonsterHealthTier;
    // How full the current third is, 0..1
    function TierShare: Single;
    // Units down the picture is drawn: the bob and the sag of the deck
    // underfoot, and its heel where the body stands; AAlpha as the deck's
    // Lift
    function DeckLift(AAlpha: Single): Single;
    // Units across the picture is drawn past its whole unit on a deck: the
    // fraction of a unit it stands past it and the deck's Glide
    function DeckSlide(AAlpha: Single): Single;
    function HitWithin(ATicks: Integer): Boolean;
    // A tick more since the last hit; Tick does it by itself
    procedure AgeHit;
    // A throw along X: the body goes ThrowStep units a tick until the way
    // is spent or a wall stands in it. A throw on top of a throw adds up.
    procedure Throw(ADeltaX: Integer);
    // Thrown and not yet at rest, or falling
    function InFlight: Boolean;
    // Where a shot lands on the body, in screen units: a hull or a disc as
    // drawn and a little more, the column of the 2008 sprite for the rest
    function HitBox: TSdlFRect;
    // Where the frame is drawn, in screen units, the deck's lift aside: the
    // cell, or a picture of the def's own size standing on the feet line
    // and centered on the cell
    function PictureBox: TSdlFRect;

    property Def: TMonsterDef read FDef;
    property X: Double read FX;
    property Y: Double read FY;
    property Screen: Integer read FScreen;
    property Tag: string read FTag;
    // The stem of the sprite list the body was born with: its set's name
    property ArtSet: string read FArtSet;
    property Life: TMonsterLife read FLife;
    property Lives: Integer read FLives;
    property LivesAll: Integer read FLivesAll;
    property Enraged: Boolean read FEnraged;
    // How full the row of lives is it fights on, or gathers, 0..1
    function RowShare: Single;
    property Direction: Boolean read FDirection;
    property TicksSinceHit: Integer read FTicksSinceHit;
    property Disc: TDisc read FDisc;
    // A sentry with no hero to watch, as of the last tick
    property Asleep: Boolean read FAsleep;
    // A scene holds its fire: it walks as ever, its gun silent until let
    // go
    property Held: Boolean read FHeld write FHeld;
    // A scene keeps it asleep: no step, no shot, no frame, the eye of its
    // hull dark
    property Dormant: Boolean read FDormant write SetDormant;
  end;

  TMonsterField = class
  private
    FMonsters: TObjectList<TMonster>;
    FAnimSets: TDictionary<string, TAnimSet>; // .mns name -> frames
    // One set and one cache per monster, both owned here.
    FSpriteSets: TObjectList<TSpriteSet>;
    FSetCaches: TObjectList<TSpriteCache>;
    FDiscArts: TObjectDictionary<string, TDiscArt>; // set name -> layers
    FHullArts: TObjectDictionary<string, THullArt>; // set name -> layers
    FRenderer: PSdlRenderer;
    FRegistry: TMonsterRegistry;
    FLevel: TLevel;
    FPads: TPadWorld;
    // The difficulty multiplier of FindMostersOnScreen (moon.dpr
    // 1092-1094): every monster born in this field - placed or
    // sky-dropped - gets its lives scaled by it
    FLivesScale: Double;
    function SpawnAt(const AMonsterId: string;
      AScreen, APlacementX, APlacementY: Integer): TMonster;
    function SpawnPlaced(const APlacement: TEntityPlacement): TMonster;
    procedure CheckSpawnIds;
    function AnimFor(const AMnsName: string): TAnimSet;
    function DiscArtFor(const ADef: TMonsterDef): TDiscArt;
    function HullArtFor(const ADef: TMonsterDef): THullArt;
  public
    // APads must outlive the field
    constructor Create(const ARenderer: PSdlRenderer;
      const ARegistry: TMonsterRegistry; const ALevel: TLevel;
      const APads: TPadWorld; ADifficulty: TDifficulty; ALivesScale: Double);
    destructor Destroy; override;

    procedure Tick(AScreen, AHeroX, AHeroY: Integer;
      const ABullets: TBurst);
    // In place of Tick while the screen is held: nobody stirs, but the
    // rows of lives over the wounded run out
    procedure TickHeld(AScreen: Integer);
    // AddMonstOnBoss1 verbatim: a random minion at cell (random(15)+1, 1)
    // - the top edge of the boss screen; gravity does the dramatic entry.
    function SpawnFromSky(const AMonsterId: string; AScreen: Integer): TMonster;
    // The same over a column of the caller's, 0-based
    function SpawnFromSkyOver(const AMonsterId: string;
      AScreen, AColumn: Integer): TMonster;
    // On the very place of a body at AX, AY: a prize put into the
    // hero's hands - the contact of the same tick collects it
    procedure SpawnOn(const AMonsterId: string; AScreen: Integer;
      AX, AY: Double);
    // A body tagged ATag standing at AX, AY - the left edge of its cell
    // and its feet - facing as told; ASpriteList '' - the monster's own
    function SpawnStanding(const AMonsterId, ASpriteList: string;
      AScreen: Integer; AX, AY: Double; const ATag: string;
      AFacesRight: Boolean): TMonster;
    // A body let in along a row: it comes in through the wall from one side
    function SpawnInLane(const AOrders: TSpawnOrders;
      AScreen: Integer): TMonster;
    // Every body that came in along a lane flies off the top
    procedure DepartGuests(AScreen: Integer);
    // The road of a chase has slid AWay under the screen: the loot on it
    // rides along
    procedure CarryLoot(AScreen: Integer; AWay: Double);
    // The live bodies of one kind on the screen
    function CountAliveOf(const AMonsterId: string; AScreen: Integer): Integer;
    // The live bodies on the screen that came in along a lane
    function CountAliveGuests(AScreen: Integer): Integer;
    // The live bodies of one kind gone out of the side come back from the
    // sky, each over a column of its own; the bodies that came back
    function ReturnSideStrays(const AMonsterId: string;
      AScreen: Integer): TArray<TMonster>;
    // One live body of the kind fallen into the pit comes back from the
    // sky over APitColumn or up to two columns beside it; False when none
    // is down there
    function TryReturnPitStray(const AMonsterId: string;
      AScreen, APitColumn: Integer; out ABody: TMonster): Boolean;
    // Any live body carrying the placement tag, on any screen - the
    // events' allDead condition asks here
    function AnyAliveTagged(const ATag: string): Boolean;
    // The events' livesBelow and enraged conditions ask here
    function AnyTaggedLivesBelow(const ATag: string; ALives: Integer): Boolean;
    function AnyTaggedEnraged(const ATag: string): Boolean;
    // The events' tactics action lands here
    procedure SetTaggedTactics(const ATag: string; ATactics: TPilotTactics);
    // The scenes' hold, kill, release and remove land here: every body
    // carrying the tag
    procedure HoldTagged(const ATag: string; AHeld: Boolean);
    procedure SmiteTagged(const ATag: string; const AEnemyBullets: TBurst);
    procedure ReleaseTagged(const ATag: string);
    procedure RemoveTagged(const ATag: string);
    // The first live body carrying the placement tag; nil when none
    function FirstAliveTagged(const ATag: string): TMonster;
    // The first body carrying the placement tag, dead or alive; nil when
    // none
    function FirstTagged(const ATag: string): TMonster;
    procedure Draw(const ASprites: TSpriteRenderer; AScreen: Integer;
      AAlpha: Single);
    // Over the monsters of the screen: the smoke of the wrecked machines
    // and of the barrels
    procedure DrawSmoke(const ACanvas: TDynamicCanvas; AScreen: Integer;
      AOrigin: TSdlPoint; AAlpha: Single);
    // Over the smoke: the sparks of the machines
    procedure DrawSparks(const ACanvas: TDynamicCanvas; AScreen: Integer;
      AOrigin: TSdlPoint; AAlpha: Single);

    property Monsters: TObjectList<TMonster> read FMonsters;
  end;

implementation

uses
  Effects.Sparks, Levels.Scenes;

const
  // The columns a body comes down from the sky over, as AddMonstOnBoss1
  // rolled them
  SkyColumns = 15;

resourcestring
  SFireOffsetOutOfRange = 'Level "%s", screen %d, cell %d,%d: fireOffset %d ' +
    'must be from 0 to below the interval of %d ticks';
  SSceneSpawnNoArt = 'Level "%s": scene "%s" brings a "%s", which has no '
    + 'spriteList of its own - the cue must name one';

function RoundHalfUp(AValue: Double): Integer;
begin
  Result := Trunc(AValue + 0.5);
end;

const
  MonsterBound = 8;
  // A hull is hit this far past its edge: the reach of a bullet's own
  // picture, and about the step a monster takes between two ticks
  HullHitMargin = 2;
  // The grid asks for the cell an inset edge of the body stands in; a
  // deck is asked for the point half a unit inside that edge - on whole
  // units the two answers agree at a deck's ends too
  DeckEdgeInset = 0.5;
  ThrowStep = 12; // units a tick: a thrown body goes as fast as a bullet
  // A picture's clock, as the logic runs, and one hover there and back
  PictureTicksPerSecond = 33;
  PictureHoverSeconds = 4;
  // A body let in along a lane slides in at LaneStep units a tick and
  // flies off the top at LaneLeaveStep
  LaneStep = 4;
  LaneLeaveStep = 8;
  SpriteResetThreshold = 8.7;
  // Patrol turns AT the right edge, not beyond it
  PatrolRightLimit = ScreenWidth - SpriteSize; // 480
  TankRageLives = 20;      // cluster5 shooters double up below this
  // The boss goes berserk below this many lives on the normal grade; the
  // mark grows with the difficulty as the lives do. 2008 had 80 on every
  // grade: the rage, the best of the fight, was its shortest part and
  // the one part a harder grade did not lengthen.
  BossRageLives = 120;
  // The aimed gun fires this many times as often in the rage. 2008 had
  // 3 - a shot every 6 ticks; here the rage presses with its rams and
  // the rebuilt arena, and 1 keeps the gun as it was before the rage.
  BossRageFireRate = 1;
  EnragedMinionTicks = 100; // rage shortens the reinforcement interval
  NeverHit = -1;
  BareSide = 14; // of a disc without its shell, units

  // Texture pixels, 2 a unit; a frame wider than this is HD art
  Frame2008Side = 64;

  // A wrecked machine smokes straight up - the point mirrors with the art:
  // enough to notice, not enough to hide the fight. Unlit until the last
  // third. The point is for a machine drawn by its frames - the engine
  // deck of the tank's; a hull brings its own.
  WreckSmoke: TBodySmoke = (
    Look: (Rate: 50; Life: 1.0; Size: 7; EndSize: 26;
      Opacity: 0.7; Angle: 90; Cone: 90; Speed: 6; Drag: 0.2; Lift: 0;
      Wind: 0; Turbulence: 3; Spin: 50; Flow: sfGusty; Frequency: 1.5;
      Heat: 0; EndTint: (R: 72; G: 72; B: 74));
    Tint: (R: 58; G: 57; B: 56);
    X: 22; Y: 13;
    Level: 0; CriticalLevel: 0.6; RampTicks: 33);

  // A barrel vents: a pale wisp all its life, a plume in the last third.
  // Thin on purpose - barrels stand in rows. The point: the cap of the
  // relief valve.
  BarrelSmoke: TBodySmoke = (
    Look: (Rate: 18; Life: 1.6; Size: 2.5; EndSize: 14;
      Opacity: 0.45; Angle: 90; Cone: 30; Speed: 7; Drag: 0.2; Lift: 3;
      Wind: 0; Turbulence: 2; Spin: 40; Flow: sfGusty; Frequency: 0.8;
      Heat: 0; EndTint: (R: 60; G: 62; B: 68));
    Tint: (R: 80; G: 82; B: 86);
    X: 21; Y: 1;
    Level: 0.4; CriticalLevel: 1; RampTicks: 16);

  // A wrecked machine shorts out: a crackle of sparks now and then, few
  // between
  WreckSparks: TSparkSourceLook = (Rate: 2; Burst: 5; Frequency: 0.7;
    Spell: 0; Pause: 0;
    Life: 0.5; Speed: 80; Angle: -90; Cone: 140; Gravity: 200; Drag: 0.85;
    Size: 2.2; Opacity: 1; Flash: 0.55; Fork: 0.25; Wall: swBounce;
    MidTint: (R: 100; G: 66; B: 27); EndTint: (R: 69; G: 14; B: 6));
  WreckSparksLevel = 1;
  WreckSparksRampTicks = 0; // a short has no ramp
  // Where the sparks leave the left-facing art of a machine drawn by its
  // frames: the hull over the tracks of the tank's
  WreckSparksX = 12;
  WreckSparksY = 19;
  WreckSparksSeedSalt = $57726B21; // "Wrk!"

  WreckShort: TLightningLook = (Reach: 16; Spread: (X: 11; Y: 7); Angle: 90;
    Cone: 360; Collide: lcNone; Size: 1; Jag: 0.26; Fork: 0.18; Frequency: 2.2;
    Strokes: 2; Life: 0.11; Leader: 0; Spell: 0; Pause: 0; Flash: 0.55;
    Jolt: 0; Tint: (R: 66; G: 74; B: 100));
  WreckShortFloor = 0.35;
  WreckShortSpan = 0.65;
  WreckShortX = 12;
  WreckShortY = 19;
  WreckShortSeedSalt = $57726B53; // "WrkS"

// Explodes and moves: a mount explodes too, but is part of the wall
function IsMachine(const ADef: TMonsterDef): Boolean;
begin
  Result := ADef.Blast.Enabled and (ADef.Movement.Kind <> mkStatic);
end;

// Explodes and is no one's enemy: the barrel
function IsExplosiveProp(const ADef: TMonsterDef): Boolean;
begin
  Result := ADef.Blast.Enabled and (ADef.Category = mcProp);
end;

// A machine, or a hull that explodes: the mount is no machine, but its hull
// has a torn plate to spark from
function ShortsOut(const ADef: TMonsterDef): Boolean;
begin
  var IsHullThatExplodes := ADef.Blast.Enabled and ADef.Hull.Enabled;
  Result := IsMachine(ADef) or IsHullThatExplodes;
end;

// ---------------------------------------------------------------------------
// TMonster
// ---------------------------------------------------------------------------

constructor TMonster.Create(const ADef: TMonsterDef; const AAnim: TAnimSet;
  ADiscArt: TDiscArt; AHullArt: THullArt; const ALevel: TLevel;
  const APads: TPadWorld; const APlacement: TEntityPlacement;
  ALivesScale: Double);
begin
  inherited Create;
  FDef := ADef;
  FAnim := AAnim;
  FLevel := ALevel;
  FPads := APads;
  FEvents := TList<TMonsterEvent>.Create;

  FScreen := APlacement.Screen;
  FTag := APlacement.Tag;
  FArtSet := ChangeFileExt(APlacement.SpriteList, '');
  // Placement coordinates are sprite-grid cells, as FindMostersOnScreen read
  FX := (APlacement.X - 1) * SpriteSize + APlacement.ShiftX;
  FY := APlacement.Y * SpriteSize;
  if APlacement.Seat <> '' then
  begin
    FX := APlacement.SeatLeft;
    FY := APlacement.SeatFeet;
  end;

  FLives := ADef.Lives;
  if APlacement.Overrides.HasLives then
    FLives := APlacement.Overrides.Lives;
  // Difficulty scale (1/1.5/2) lands on whatever the placement resolved
  // to, per FindMostersOnScreen of 2008. The exact rounding lived in
  // monst.pas (not on hand) - RoundHalfUp per project convention.
  // TODO: verify the rounding against monst.pas (tracked: PORTING-NOTES)
  FLives := RoundHalfUp(FLives * ALivesScale);
  FLivesAll := FLives;
  FLivesBorn := FLives;
  FRageLives := RoundHalfUp(BossRageLives * ALivesScale);
  // The first row is the lives above the rage's
  if FDef.Boss.RageScene then
    FLivesAll := FLives - FRageLives;

  FStep := ADef.Movement.Speed;
  if APlacement.Overrides.HasSpeed then
    FStep := APlacement.Overrides.Speed;

  // 2008 monsters spawn heading LEFT - toward the approaching hero
  FDirection := False;
  if APlacement.Overrides.HasDirection then
    FDirection := APlacement.Overrides.Direction <> 0;

  FCanShoot := ADef.Attack.HasAttack;
  if APlacement.Overrides.HasCanShoot then
    FCanShoot := FCanShoot and APlacement.Overrides.CanShoot;
  FFireEveryTicks := ADef.Attack.FireEveryTicks;
  FFireStart := FireStartOf(APlacement);
  FTimeOfFire := FFireStart;
  FAsleep := ADef.Attack.Sentry.Enabled;

  FSecret := False; // placement 'secret' flag arrives via level JSON later
  FTicksSinceHit := NeverHit;

  FLife := mlAlive;
  FCurrentSprite := 1;
  if FDirection then
    FAction := maWalkRight
  else
    FAction := maWalkLeft;
  if ADef.Movement.Kind = mkStatic then
    FAction := maWalkLeft; // static types 'walk' with step 0, as in 2008
  if ADef.Movement.Kind = mkBossFly then
  begin
    FAction := maFlying;
    FPilot := TPilot.Create(ALevel, APads, APlacement.Screen,
      ADef.Movement.Speed);
    FBossMinionTimer := ADef.Boss.SpawnEveryTicks;
  end;

  if IsMachine(ADef) then
    CreateSmoke(WreckSmoke)
  else if IsExplosiveProp(ADef) then
    CreateSmoke(BarrelSmoke);
  if ShortsOut(ADef) then
  begin
    CreateWreckSparks;
    CreateWreckShort;
  end;
  if ADiscArt <> nil then
    FDisc := TDisc.Create(ADef.Disc, ADiscArt, ArtCenter);
  if AHullArt <> nil then
  begin
    FHull := THull.Create(ADef.Hull, AHullArt);
    FHullX := FX;
    if FAsleep then
      FHull.Doze;
  end;
  if ADef.DamageCap.Enabled then
    FDamageWindow := TDamageWindow.Create(ADef.DamageCap);
end;

destructor TMonster.Destroy;
begin
  FDamageWindow.Free;
  FPilot.Free;
  FHull.Free;
  FDisc.Free;
  FShort.Free;
  FSparks.Free;
  FSmoke.Free;
  FEvents.Free;
  inherited;
end;

// The offset is held against the monster's own interval, which a level does
// not know
function TMonster.FireStartOf(const APlacement: TEntityPlacement): Integer;
begin
  Result := 0;
  if not APlacement.Overrides.HasFireOffset then
    Exit;

  var Offset := APlacement.Overrides.FireOffset;
  if (Offset < 0) or (Offset >= FFireEveryTicks) then
    raise ELevelError.CreateFmt(SFireOffsetOutOfRange, [FLevel.Id,
      APlacement.Screen, APlacement.X, APlacement.Y, Offset, FFireEveryTicks]);
  Result := Offset;
end;

function TMonster.SpawnSeed: Cardinal;
begin
  Result := (Cardinal(Round(FX)) shl 16) xor Cardinal(Round(FY));
end;

// Seeded by the spawn point, so two bodies on one screen do not puff in
// step
procedure TMonster.CreateSmoke(const ABodySmoke: TBodySmoke);
begin
  FBodySmoke := ABodySmoke;
  var SmokePlacement := Default(TDynamicPlacement);
  SmokePlacement.Tint := ABodySmoke.Tint;
  FSmoke := TSmoke.CreateLook(SmokePlacement, ABodySmoke.Look,
    ABodySmoke.Level, SpawnSeed);
end;

// Unlit like the smoke, and seeded apart from it. The tint is the
// color of a fresh spark: white heat.
procedure TMonster.CreateWreckSparks;
begin
  var WreckPlacement := Default(TDynamicPlacement);
  WreckPlacement.Tint := TColorTint.Neutral;
  FSparks := TSparks.CreateLook(WreckPlacement, WreckSparks, 0,
    SpawnSeed xor WreckSparksSeedSalt);
  FSparks.UseSolid(SolidUnderPoint);
end;

procedure TMonster.CreateWreckShort;
begin
  FShort := TLightning.CreateLook(Default(TDynamicPlacement), WreckShort, 0,
    SpawnSeed xor WreckShortSeedSalt);
  FShort.UseSolid(SolidUnderPoint);
end;

function TMonster.SolidUnderPoint(AX, AY: Single): Boolean;
begin
  Result := FLevel.SolidAtPoint(FScreen, AX, AY) or
    FPads.BodyAt(FScreen, AX, AY);
end;

procedure TMonster.WreckIfCritical;
begin
  if FWrecked or (HealthTier <> htCritical) then
    Exit;
  FWrecked := True;
  if FSmoke <> nil then
    FSmoke.FadeTo(FBodySmoke.CriticalLevel, FBodySmoke.RampTicks);
  if FSparks <> nil then
    FSparks.FadeTo(WreckSparksLevel, WreckSparksRampTicks);
end;

procedure TMonster.TickSmoke;
begin
  if FSmoke = nil then
    Exit;

  var Spot := BodyPoint(FBodySmoke.X, FBodySmoke.Y, FDef.Hull.Smoke);
  FSmoke.Tick(Spot.X, Spot.Y, (FLife = mlAlive) and not Transforms);
end;

procedure TMonster.TickSparks;
begin
  if FSparks = nil then
    Exit;

  var Spot := BodyPoint(WreckSparksX, WreckSparksY, FDef.Hull.Sparks);
  FSparks.Tick(Spot.X, Spot.Y, (FLife = mlAlive) and not Transforms);
end;

procedure TMonster.TickShort;
begin
  if FShort = nil then
    Exit;

  if FWrecked then
  begin
    var ShortLevel: Single := WreckShortFloor + WreckShortSpan * (1 - TierShare);
    FShort.FadeTo(ShortLevel, 0);
  end;

  var Spot := BodyPoint(WreckShortX, WreckShortY, FDef.Hull.Sparks);
  FShort.Tick(Spot.X, Spot.Y, (FLife = mlAlive) and not Transforms);
end;

procedure TMonster.DrawSmoke(const ACanvas: TDynamicCanvas;
  AOrigin: TSdlPoint; AAlpha: Single);
begin
  if (FSmoke <> nil) and not DiesInScene then
    FSmoke.Draw(ACanvas, FSmoke.Origin.X + AOrigin.X,
      FSmoke.Origin.Y + AOrigin.Y, AAlpha);
end;

procedure TMonster.DrawSparks(const ACanvas: TDynamicCanvas;
  AOrigin: TSdlPoint; AAlpha: Single);
begin
  if FSparks <> nil then
    FSparks.Draw(ACanvas, FSparks.Origin.X + AOrigin.X,
      FSparks.Origin.Y + AOrigin.Y, AAlpha);
  if FShort <> nil then
    FShort.Draw(ACanvas, FShort.Origin.X + AOrigin.X,
      FShort.Origin.Y + AOrigin.Y, AAlpha);
end;

procedure TMonster.TickDisc;
var
  Drive: TDiscDrive;
begin
  if FDisc = nil then
    Exit;
  Drive.Center := ArtCenter;
  Drive.Hero := EyeTarget;
  Drive.SpinScale := FStep / Max(1, FDef.Movement.Speed);
  if FPilot <> nil then
    Drive.SpinScale := FPilot.SpinScale(Drive.SpinScale);
  Drive.Wear := Wear(FDef.Disc.WearFull);
  Drive.Charge := ShotCharge;
  Drive.Brisk := Transforms;
  if Transforms then
  begin
    Drive.SpinScale := FWhirl;
    Drive.Charge := Ord(FRageStage = rsGathering);
    // Dead, it looks at nothing
    if FRageStage <> rsGathering then
      Drive.Hero := Drive.Center;
  end;
  FDisc.Tick(Drive);
end;

// A step and a shove roll the body on its wheels; a deck carries it with
// the wheels at rest
procedure TMonster.TickHull;
begin
  if FHull = nil then
    Exit;
  var Rolled := FX - FHullX - FCarriedX;
  FHullX := FX;
  FHull.Awake := not FAsleep;
  FHull.Tick(Wear(FDef.Hull.WearFull), ShotCharge, Rolled);
end;

// The hero - or the point a ram has locked on; a stunned eye looks at
// nothing and comes back to the middle
function TMonster.EyeTarget: TSdlFPoint;
begin
  Result.X := FHeroX + SpriteSize / 2;
  Result.Y := FHeroY - SpriteSize / 2;
  if FPilot = nil then
    Exit;

  case FPilot.Gaze of
    pgAimPoint:
      begin
        Result.X := FPilot.AimPoint.X;
        Result.Y := FPilot.AimPoint.Y;
      end;
    pgNowhere:
      Result := ArtCenter;
  end;
end;

// The middle of the sprite: Y is its feet line
function TMonster.ArtCenter: TSdlFPoint;
begin
  Result.X := FX + SpriteSize / 2;
  Result.Y := FY - SpriteSize / 2;
end;

// On whole units, as a frame stands: the picture, the hitbox and the smoke
// stay glued. A hull that flies hangs in the middle of the sprite; one
// that gravity pulls stands on the feet line, whatever its height.
function TMonster.HullStand: THullStand;
begin
  Result := Default(THullStand);
  Result.Center := ArtCenter;
  Result.Center.X := Round(Result.Center.X);
  Result.Center.Y := Round(Result.Center.Y);
  if FDef.AffectedByGravity then
    Result.Center.Y := Round(FY) - FDef.Hull.Height / 2;
  Result.Mirrored := FDef.Hull.Mirrors and FacesRight;
end;

function BoxAround(const ACenter: TSdlFPoint; AWidth, AHeight: Double): TSdlFRect;
begin
  Result.X := ACenter.X - AWidth / 2;
  Result.Y := ACenter.Y - AHeight / 2;
  Result.W := AWidth;
  Result.H := AHeight;
end;

function TMonster.HitBox: TSdlFRect;
begin
  // With its shell off a shot has the hub to hit, and flies through the
  // rest
  if FRageStage in [rsBare, rsGathering] then
    Exit(BoxAround(ArtCenter, BareSide, BareSide));
  if FDisc <> nil then
    Exit(BoxAround(ArtCenter, FDef.Disc.Side, FDef.Disc.Side));
  if FHull <> nil then
    Exit(BoxAround(HullStand.Center, FDef.Hull.Width + 2 * HullHitMargin,
      FDef.Hull.Height + 2 * HullHitMargin));

  Result.X := FX + MonsterBound;
  Result.Y := FY - SpriteSize;
  Result.W := SpriteSize - 2 * MonsterBound;
  Result.H := SpriteSize;
end;

// The picture where the cell stands it, turned and lifted as its clock
// says
procedure TMonster.DrawPicture(const ASprites: TSpriteRenderer;
  ATexture: PSdlTexture; AMirrored: Boolean; AAlpha: Single);
begin
  var Box := PictureBox;
  var Seconds := (FAgeTicks + AAlpha) / PictureTicksPerSecond;
  var Middle: TSdlFPoint;
  Middle.X := Box.X + Box.W / 2;
  Middle.Y := Box.Y + Box.H / 2 -
    FDef.Picture.Hover * Sin(2 * Pi * Seconds / PictureHoverSeconds);
  var Angle: Double := 0;
  if FDef.Picture.TurnSeconds > 0 then
    Angle := 360 * Frac(Seconds / FDef.Picture.TurnSeconds);
  ASprites.DrawSized(ATexture, Middle, Box.W, Box.H, 1, AMirrored, Angle);
end;

function TMonster.PictureBox: TSdlFRect;
begin
  Result.W := SpriteSize;
  Result.H := SpriteSize;
  if FDef.Picture.Enabled then
  begin
    Result.W := FDef.Picture.Width;
    Result.H := FDef.Picture.Height;
  end;
  Result.X := Round(FX) + (SpriteSize - Result.W) / 2;
  Result.Y := Round(FY) - Result.H;
end;

function TMonster.Wear(AWearFull: Double): Single;
begin
  if FLivesBorn <= 0 then
    Exit(0);
  Result := EnsureRange((1 - FLives / FLivesBorn) / AWearFull, 0.0, 1.0);
end;

function TMonster.HeroInSentryStrip: Boolean;
begin
  var Across := Abs(FHeroX + SpriteSize / 2 - ArtCenter.X);
  var IsBelow := FHeroY > FY;
  Result := IsBelow and (Across <= FDef.Attack.Sentry.Reach);
end;

function TMonster.SentrySleeps: Boolean;
begin
  if not FDef.Attack.Sentry.Enabled then
    Exit(False);

  var IsArmed := FCanShoot and (FLife = mlAlive);
  var Watches := IsArmed and HeroInSentryStrip;
  Result := not Watches;
end;

// 1 on the tick of a shot, rising toward it over the last TelegraphTicks
function TMonster.ShotCharge: Single;
const
  TelegraphTicks = 10;
begin
  if FFired then
    Exit(1);
  if FAsleep then
    Exit(0);
  if PilotHoldsGun then
    Exit(FPilot.Charge);
  if not FCanShoot then
    Exit(0);
  var TicksLeft := FFireEveryTicks - FTimeOfFire;
  Result := EnsureRange(1 - TicksLeft / TelegraphTicks, 0.0, 1.0);
end;

// 2008 art faces left; a monster standing still keeps its direction
function TMonster.FacesRight: Boolean;
begin
  if FAction = maStand then
    Exit(FDirection);
  Result := FAction = maWalkRight;
end;

function TMonster.Mirrored: Boolean;
begin
  Result := FacesRight;
end;

// A point of the left-facing art on the screen: it mirrors with the body.
// A hull has points of its own and mirrors them only if it mirrors itself.
function TMonster.BodyPoint(AArtX, AArtY: Integer;
  const AHullPoint: THullPoint): TSdlFPoint;
begin
  if FHull <> nil then
    Exit(FHull.Spot(HullStand, AHullPoint));

  var PointX := AArtX;
  if FacesRight then
    PointX := SpriteSize - AArtX;
  Result.X := Round(FX) + PointX;
  Result.Y := Round(FY) - SpriteSize + AArtY;
end;

function TMonster.DrainEvent: TMonsterEvent;
begin
  if FEvents.Count = 0 then
    Exit(meNone);
  Result := FEvents[0];
  FEvents.Delete(0);
end;

// The lives at the top of the given third; the crosshair's boundaries
function TMonster.ThirdMark(AThirds: Integer): Integer;
begin
  Result := Round(FLivesAll * AThirds / 3);
end;

// What is left of the row of lives it fights on
function TMonster.RowLives: Integer;
begin
  Result := FLives;
  if FDef.Boss.RageScene and not FEnraged then
    Result := FLives - FRageLives;
end;

function TMonster.RowShare: Single;
begin
  if Transforms then
    Exit(FGathered);
  Result := EnsureRange(RowLives / Max(1, FLivesAll), 0.0, 1.0);
end;

function TMonster.HealthTier: TMonsterHealthTier;
begin
  if RowLives > ThirdMark(2) then
    Result := htHale
  else if RowLives > ThirdMark(1) then
    Result := htWounded
  else
    Result := htCritical;
end;

function TMonster.TierShare: Single;
var
  Lower, Upper: Integer;
begin
  case HealthTier of
    htHale:
      begin
        Lower := ThirdMark(2);
        Upper := FLivesAll;
      end;
    htWounded:
      begin
        Lower := ThirdMark(1);
        Upper := ThirdMark(2);
      end;
  else
    Lower := 0;
    Upper := ThirdMark(1);
  end;
  if Upper <= Lower then
    Exit(1);
  Result := EnsureRange((RowLives - Lower) / (Upper - Lower), 0.0, 1.0);
end;

procedure TMonster.AgeHit;
begin
  if FTicksSinceHit <> NeverHit then
    Inc(FTicksSinceHit);
end;

function TMonster.HitWithin(ATicks: Integer): Boolean;
begin
  Result := (FTicksSinceHit <> NeverHit) and (FTicksSinceHit < ATicks);
end;

// --- coordinate and collision oracles, verbatim -----------------------------

function TMonster.CellOfX(APixel: Integer): Integer;
begin
  Result := Trunc(ScreenCols * APixel / ScreenWidth + 1);
end;

function TMonster.CellOfY(APixel: Integer): Integer;
begin
  Result := Trunc(ScreenRows * APixel / ScreenHeight + 1);
end;

function TMonster.Solid(ACol, ARow: Integer): Boolean;
begin
  Result := FLevel.SolidAt(FScreen, ACol - 1, ARow - 1);
end;

function TMonster.FloorAhead(ACol: Integer; AX: Double): Boolean;
begin
  Result := Solid(ACol, CellOfY(Round(FY))) or
    (FPads.DeckUnder(FScreen, AX, AX, FY) <> nil);
end;

// Either inset edge of the body on a deck, as either one on the grid's
// floor holds it
function TMonster.StandsOnDeck: Boolean;
begin
  Result := FPads.DeckUnder(FScreen, FX + MonsterBound + DeckEdgeInset,
    FX + SpriteSize - MonsterBound - DeckEdgeInset, FY) <> nil;
end;

// Verbatim: 'if canigodown and typ<>платформа and typ<>крепление' -
// now a data flag instead of type names. A deck holds the feet too.
procedure TMonster.FallIfUnsupported;
begin
  if CanGoDown and not StandsOnDeck and FDef.AffectedByGravity then
  begin
    FAction := maFalling;
    FFallDriftX := FCarriedX;
  end;
end;

// Before the tick: the deck the body lay on a tick ago takes it where it
// went - across while no wall stands in the way. Pulled from under it by
// a wall, the body falls, the dead and the gun that never walks too. A
// falling body is not carried: it lands by MoveFalling alone. Nor is a
// body gravity does not pull: level with a deck, it hangs in the air
// over it and does not lie on it.
procedure TMonster.RideDeck;
begin
  if (FAction in [maFlying, maFalling]) or not FDef.AffectedByGravity or
    FDef.Anchored then
    Exit;
  var Deck := FPads.DeckCarrying(FScreen, FX + MonsterBound + DeckEdgeInset,
    FX + SpriteSize - MonsterBound - DeckEdgeInset, FY);
  if Deck = nil then
    Exit;

  FY := Deck.Top;
  CarryX(Deck.MotionX);

  // Pulled off by a wall: it drops where it stands
  if not StandsOnDeck and CanGoDown and FDef.AffectedByGravity then
  begin
    FAction := maFalling;
    FFallDriftX := 0;
  end;
end;

// A unit at a time, the wall asked before every one, as ShoveX: a knocked
// deck goes several units a tick, more than one look ahead vouches for
procedure TMonster.CarryX(AWay: Double);
begin
  var Rest := AWay;
  while Rest <> 0 do
  begin
    var Step := EnsureRange(Rest, -1.0, 1.0);
    if (Step < 0) and not CanGoLeftWallOnly then
      Exit;
    if (Step > 0) and not CanGoRightWallOnly then
      Exit;
    FX := FX + Step;
    Rest := Rest - Step;
  end;
end;

function TMonster.DrawnDeck: TPad;
begin
  if (FAction = maFlying) or not FDef.AffectedByGravity then
    Exit(nil);
  Result := FPads.DeckUnder(FScreen, FX + MonsterBound + DeckEdgeInset,
    FX + SpriteSize - MonsterBound - DeckEdgeInset, FY);
end;

function TMonster.DeckLift(AAlpha: Single): Single;
begin
  var Deck := DrawnDeck;
  if Deck = nil then
    Exit(0);
  Result := Deck.Lift(AAlpha) + Deck.HeelLift(FX + SpriteSize / 2, AAlpha);
end;

function TMonster.DeckSlide(AAlpha: Single): Single;
begin
  var Deck := DrawnDeck;
  if Deck = nil then
    Exit(0);
  Result := FX - Round(FX) + Deck.Glide(AAlpha).X;
end;

function TMonster.CanGoLeftEdgeAware: Boolean;
begin
  // Wall ahead OR no floor ahead - both turn the patroller around
  Result := True;
  if FX < 2 then
    Exit(False);
  var AheadCol := CellOfX(Round(FX) + MonsterBound);
  if Solid(AheadCol, CellOfY(Round(FY)) - 1) or
     not FloorAhead(AheadCol, Round(FX) + MonsterBound + DeckEdgeInset) then
    Result := False;
end;

function TMonster.CanGoRightEdgeAware: Boolean;
begin
  Result := True;
  if FX > PatrolRightLimit then
    Exit(False);
  var Pixel := Round(FX) - MonsterBound;
  var AheadCol := CellOfX(Pixel);
  if Pixel mod SpriteSize <> 0 then
    Inc(AheadCol); // BelongToXSprite[2]
  var EdgeX := Round(FX) + SpriteSize - MonsterBound - DeckEdgeInset;
  if Solid(AheadCol, CellOfY(Round(FY)) - 1) or
     not FloorAhead(AheadCol, EdgeX) then
    Result := False;
end;

function TMonster.CanGoLeftWallOnly: Boolean;
begin
  Result := True;
  if FX < 2 then
    Exit(False);
  if Solid(CellOfX(Round(FX) + MonsterBound), CellOfY(Round(FY)) - 1) then
    Result := False;
end;

function TMonster.CanGoRightWallOnly: Boolean;
begin
  Result := True;
  if FX > PatrolRightLimit then
    Exit(False);
  var Pixel := Round(FX) - MonsterBound;
  var AheadCol := CellOfX(Pixel);
  if Pixel mod SpriteSize <> 0 then
    Inc(AheadCol);
  if Solid(AheadCol, CellOfY(Round(FY)) - 1) then
    Result := False;
end;

function TMonster.CanGoDown: Boolean;
begin
  // Verbatim monster CanIGoDown: it probes y+3 - the cell UNDER the
  // feet. (The hero's version probes y-3 with different offsets; the
  // one wrong sign here once turned every barrel into a trampoline.)
  Result := True;
  if Solid(CellOfX(Round(FX) + MonsterBound), CellOfY(Round(FY) + 3)) then
    Result := False;
  if CellOfX(Round(FX)) <> ScreenCols then
  begin
    var Pixel := Round(FX) - MonsterBound;
    var Col := CellOfX(Pixel);
    if Pixel mod SpriteSize <> 0 then
      Inc(Col);
    if Solid(Col, CellOfY(Round(FY) + 3)) then
      Result := False;
  end;
end;

// The cell the art of the body would reach one unit on, in every row the
// body stands in: a body that is falling is two rows tall
function TMonster.ShoveBlocked(AStep: Integer): Boolean;
begin
  var EdgeX := Round(FX) + AStep;
  if AStep < 0 then
    Inc(EdgeX, MonsterBound)
  else
    Inc(EdgeX, SpriteSize - MonsterBound - 1);

  var Col := CellOfX(EdgeX);
  for var i := CellOfY(Round(FY) - SpriteSize) to CellOfY(Round(FY) - 1) do
    if Solid(Col, i) then
      Exit(True);
  Result := False;
end;

procedure TMonster.ShoveX(ADeltaX: Integer);
begin
  // An impulse (bullet knockback) may not go anywhere walking could not:
  // the wall-only oracles probe one cell ahead of the CURRENT position,
  // so a multi-unit jump after a single check can overshoot into a solid
  // cell. Stepping unit by unit re-asks the oracle at every position.
  // The oracles answer for the cell the body stands in, so a step can
  // leave a sliver of the art in the wall, and a body falling past rests
  // on that sliver in mid-air: ShoveBlocked asks about the cell the step
  // lands in.
  var StepDir := Sign(ADeltaX);
  for var i := 1 to Abs(ADeltaX) do
  begin
    if (StepDir < 0) and not CanGoLeftWallOnly then
      Exit;
    if (StepDir > 0) and not CanGoRightWallOnly then
      Exit;
    if ShoveBlocked(StepDir) then
      Exit;
    FX := FX + StepDir;
  end;
end;

procedure TMonster.Throw(ADeltaX: Integer);
begin
  if not FDef.Anchored then
    Inc(FThrown, ADeltaX);
end;

function TMonster.InFlight: Boolean;
begin
  Result := (FThrown <> 0) or (FAction = maFalling);
end;

// A tick of the throw, through ShoveX: the wall is asked before every
// unit. A wall on the way ends the throw - the rest of it is not kept
// for the body to slide off later.
procedure TMonster.SlideThrown;
begin
  if FThrown = 0 then
    Exit;
  var Step := EnsureRange(FThrown, -ThrowStep, ThrowStep);
  var Before := FX;
  ShoveX(Step);
  if FX - Before = Step then
    Dec(FThrown, Step)
  else
    FThrown := 0;
end;

// --- behavior ---------------------------------------------------------------

// The muzzle of the hull in a bullet's units: its picture hangs a sprite
// above its Y
function TMonster.MuzzleSpot: TSdlFPoint;
begin
  Result := FHull.Spot(HullStand, FDef.Hull.Muzzle);
  Result.Y := Result.Y + SpriteSize;
end;

procedure TMonster.FireAt(const ABullets: TBurst);

  procedure AimedShot(ACount: Integer; AOffsetX: Integer);
  begin
    // Verbatim boss/shooter2 aiming: arccos with quadrant fix
    var DeltaX := FX - FHeroX;
    var DeltaY := FY - FHeroY;
    var Distance := Round(Sqrt(DeltaX * DeltaX + DeltaY * DeltaY));
    if Distance = 0 then
      Exit;
    // 2008 had whole coordinates, so |DeltaX| <= Distance held by itself.
    // The pilot flies on fractions: a rounded-down Distance pushes the
    // ratio past 1 and ArcCos answers NaN. On whole coordinates the
    // clamp is a no-op, so the 2008 shooters aim exactly as before.
    var Cosine := EnsureRange(DeltaX / Distance, -1.0, 1.0);
    var Angle := Round(57.296 * ArcCos(Cosine));
    if FHeroY >= FY then
      Angle := Angle + 180
    else
      Angle := -Angle + 180;

    var MuzzleX: Double := FX + SpriteSize div 4;
    var MuzzleY: Double := FY + SpriteSize div 4;
    var MuzzleRadius := FDef.Disc.Muzzle;
    if MuzzleRadius > 0 then
    begin
      MuzzleX := FX + SpriteSize / 2 - DeltaX / Distance * MuzzleRadius;
      MuzzleY := FY + SpriteSize / 2 - DeltaY / Distance * MuzzleRadius;
    end;
    for var i := 0 to ACount - 1 do
      ABullets.NewBullet(FDef.Attack.BulletSpeed, MuzzleX + i * AOffsetX,
        MuzzleY, Angle, 0, True);
  end;

begin
  case FDef.Attack.Pattern of
    apAimedSingle:
      AimedShot(1, 0);

    apAimedDouble:
      AimedShot(2, FDef.Attack.SecondBulletOffsetX);

    apRainVolley:
      begin
        var FirstX: Double := FX + SpriteSize div 4 - 4;
        var RowY: Double := FY + SpriteSize div 4;
        if FDef.Hull.HasMuzzle then
        begin
          var Muzzle := MuzzleSpot;
          FirstX := Muzzle.X -
            (FDef.Attack.VolleyCount - 1) * FDef.Attack.VolleySpacingX / 2;
          RowY := Muzzle.Y;
        end;
        for var i := 0 to FDef.Attack.VolleyCount - 1 do
          ABullets.NewBullet(FDef.Attack.BulletSpeed,
            FirstX + i * FDef.Attack.VolleySpacingX, RowY,
            FDef.Attack.AngleDeg, 0, True);
      end;

    apStraightSingle, apStraightCluster5:
      begin
        var Angle := 0;
        var BaseX := FX + SpriteSize * 3 / 4;
        if FAction in [maWalkLeft, maFalling] then
        begin
          Angle := 180;
          BaseX := FX + SpriteSize / 4;
        end;
        var BaseY := FY + SpriteSize / 4;
        if FDef.Hull.HasMuzzle then
        begin
          var Muzzle := MuzzleSpot;
          BaseX := Muzzle.X;
          BaseY := Muzzle.Y;
        end;
        ABullets.NewBullet(FDef.Attack.BulletSpeed, BaseX, BaseY,
          Angle, 0, True);
        if FDef.Attack.Pattern = apStraightCluster5 then
        begin
          var Offset := FDef.Attack.ClusterOffset;
          ABullets.NewBullet(FDef.Attack.BulletSpeed, BaseX + Offset,
            BaseY, Angle, 0, True);
          ABullets.NewBullet(FDef.Attack.BulletSpeed, BaseX,
            BaseY + Offset, Angle, 0, True);
          ABullets.NewBullet(FDef.Attack.BulletSpeed, BaseX - Offset,
            BaseY, Angle, 0, True);
          ABullets.NewBullet(FDef.Attack.BulletSpeed, BaseX,
            BaseY - Offset, Angle, 0, True);
        end;
      end;
  end;
end;

// One bullet out of every port of the disc, straight along its barrel.
// The ports have turned with the rim: SDL counts that angle clockwise,
// the ports and the bullets count theirs counterclockwise.
procedure TMonster.FirePorts(const ABullets: TBurst);
begin
  for var PortAngle in FDef.Disc.PortAngles do
  begin
    var Angle := PortAngle - FDisc.Pose.Angle;
    // Whole turns off: a bullet's own trigonometry (degrees / 57) drifts
    // with the size of the angle
    Angle := Angle - 360 * Floor(Angle / 360);
    var Radians := DegToRad(Angle);
    // The middle of the disc in a bullet's units: its picture hangs a
    // sprite above its Y
    ABullets.NewBullet(FDef.Attack.BulletSpeed,
      FX + SpriteSize / 2 + Cos(Radians) * FDef.Disc.Muzzle,
      FY + SpriteSize / 2 - Sin(Radians) * FDef.Disc.Muzzle,
      Round(Angle), 0, True);
  end;
end;

function TMonster.PilotBusy: Boolean;
begin
  Result := (FPilot <> nil) and FPilot.Busy;
end;

function TMonster.PilotHoldsGun: Boolean;
begin
  Result := (FPilot <> nil) and FPilot.GunHeld;
end;

procedure TMonster.SetTactics(ATactics: TPilotTactics);
begin
  if FPilot <> nil then
    FPilot.SetTactics(ATactics);
end;

procedure TMonster.NoteHeroContact;
begin
  if FPilot <> nil then
    FPilot.NoteHeroContact;
end;

function TMonster.LastCrash: TPilotCrash;
begin
  Result := FPilot.LastCrash;
end;

procedure TMonster.HoldLap(AHold: Boolean);
begin
  if FPilot <> nil then
    FPilot.HoldLap(AHold);
end;

function TMonster.FliesLap: Boolean;
begin
  Result := (FPilot <> nil) and FPilot.FliesLap;
end;

function TMonster.LapAhead(ATicks: Integer): TArray<TLapStep>;
begin
  Result := [];
  if FPilot <> nil then
    Result := FPilot.LapAhead(FX, FY, ATicks);
end;

// Shared by MoveWalking and MoveFlying - the same frame clock
procedure TMonster.AdvanceFrame;
begin
  FCurrentSprite := FCurrentSprite + FDef.AnimFreq;
  if FCurrentSprite > SpriteResetThreshold then
    FCurrentSprite := 1;
end;

// The patrol flip shared by both patrol kinds: walk while the oracle
// allows, turn around when it refuses. Callers pass the oracle pair -
// edge-aware or wall-only - already evaluated (the oracles are pure
// probes, so the eager extra call is free of side effects).
procedure TMonster.PatrolStep(ACanLeft, ACanRight: Boolean);
begin
  if FAction = maWalkLeft then
  begin
    if ACanLeft then
      FX := FX - FStep
    else
      FAction := maWalkRight;
  end
  else
  begin
    if ACanRight then
      FX := FX + FStep
    else
      FAction := maWalkLeft;
  end;
end;

procedure TMonster.MoveWalking;
begin
  AdvanceFrame;

  // An emplacement (step 0) is never 'blocked': the patrol flip is the
  // ONLY thing that ever changes a walker's facing, and it fires only
  // on a blocked oracle - so a speed-0 gunner froze at its spawn facing
  // forever (the pit tank shot left at a hero standing to its right,
  // report 2026-07-21). A gun that cannot drive can still turn the
  // turret: face the hero, chaser-style. Straight-shooters only - their
  // fire direction IS the facing; aimed/rain gunners target by
  // coordinates, and mirroring a wall mount would detach it from its
  // wall, so they keep the frozen 2008 look.
  if (FStep = 0) and
     (FDef.Attack.Pattern in [apStraightSingle, apStraightCluster5]) then
  begin
    if FX > FHeroX then
      FAction := maWalkLeft
    else if FX < FHeroX then
      FAction := maWalkRight;
    Exit;
  end;

  case FDef.Movement.Kind of
    mkPatrol, mkStatic:
      PatrolStep(CanGoLeftEdgeAware, CanGoRightEdgeAware);

    mkPatrolNoEdgeCheck:
      PatrolStep(CanGoLeftWallOnly, CanGoRightWallOnly);

    mkChaseHero:
      if FLife = mlAlive then
      begin
        if (FAction = maWalkLeft) and CanGoLeftWallOnly then
          FX := FX - FStep;
        if (FAction = maWalkRight) and CanGoRightWallOnly then
          FX := FX + FStep;
        if FX > FHeroX then
          FAction := maWalkLeft
        else if FX < FHeroX then
          FAction := maWalkRight
        else
          FAction := maStand;
      end;
  end;

  FallIfUnsupported;
end;

procedure TMonster.MoveFalling;
const
  // Verbatim: below this line the original kept falling out of the
  // world instead of snapping to a cell
  BelowFloorY = ScreenHeight - 17; // 367
  // The bottom of the pit, a screen under the floor: what fell there
  // hangs, still in the pit, for an event to bring back. Falling on, half
  // an hour of gravity takes the feet past the reach of an Integer cell
  PitBottomY = 2 * ScreenHeight;
begin
  if FY >= PitBottomY then
  begin
    FY := PitBottomY;
    Exit;
  end;
  // A fall starts at no speed and the feet stay level with the deck for a
  // few ticks: without the drift a deck moving the same way slides back
  // under them and lands them, over and over
  CarryX(FFallDriftX);
  if CanGoDown or (FY > BelowFloorY) then
  begin
    var PrevY := FY;
    FY := FY + Round(FAcceleration);
    FAcceleration := FAcceleration + (FStep + 1) / 20; // monster gravity
    // A deck the feet came down onto lands them as the grid's floor does
    var Deck := FPads.DeckCrossed(FScreen, FX + MonsterBound + DeckEdgeInset,
      FX + SpriteSize - MonsterBound - DeckEdgeInset, PrevY, FY, nil);
    if Deck = nil then
      Exit;
    Deck.Press(FAcceleration);
    FY := Deck.Top;
  end
  else
  begin
    FY := FY + 16;
    FY := (CellOfY(Round(FY)) - 1) * SpriteSize; // exact landing snap
  end;
  FLanded := True;
  FAcceleration := 0;
  FFallDriftX := 0;
  if FDef.Movement.Kind = mkChaseHero then
  begin
    if FX > FHeroX then
      FAction := maWalkLeft
    else
      FAction := maWalkRight;
  end
  else if FDirection then
    FAction := maWalkRight
  else
    FAction := maWalkLeft;
end;

procedure TMonster.MoveFlying;
var
  Brief: TPilotBrief;
begin
  AdvanceFrame;
  Brief.Step := FStep;
  Brief.HeroX := FHeroX;
  Brief.HeroY := FHeroY;
  Brief.BodyAlive := FLife = mlAlive;
  FPilot.Tick(FX, FY, Brief);
  if FPilot.Crashed then
    FEvents.Add(meBossCrashed);
  if FPilot.OwesPrize then
    FEvents.Add(meBossOwesPrize);
end;

// The wall is not asked: the body comes through it, and leaves over it
procedure TMonster.MoveInLane;
begin
  case FLane.Phase of
    lpEntering:
      SlideIn;
    lpLeaving:
      FlyAway;
  end;
end;

procedure TMonster.SlideIn;
begin
  var Remaining := FLane.InsideX - FX;
  if Abs(Remaining) <= LaneStep then
  begin
    FX := FLane.InsideX;
    FLane.Phase := lpOnLane;
    Exit;
  end;
  FX := FX + Sign(Remaining) * LaneStep;
end;

procedure TMonster.FlyAway;
begin
  FY := FY - LaneLeaveStep;
  if FY < -SpriteSize then
    FLane.Phase := lpGone;
end;

procedure TMonster.Tick(AHeroX, AHeroY: Integer; const ABullets: TBurst);
begin
  if FGone then
    Exit;
  FLanded := False;
  FHeroX := AHeroX;
  FHeroY := AHeroY;
  Inc(FAgeTicks);
  AgeHit;
  if Transforms then
  begin
    TickTransforming;
    Exit;
  end;
  var BeforeRide := FX;
  RideDeck;
  FCarriedX := FX - BeforeRide;
  SlideThrown;
  if FDamageWindow <> nil then
    FDamageWindow.Advance;

  if FDef.Category = mcBoss then
  begin
    Dec(FBossMinionTimer);
    if FBossMinionTimer = 0 then
    begin
      FBossMinionTimer := FDef.Boss.SpawnEveryTicks;
      if FEnraged then
        FBossMinionTimer := EnragedMinionTicks;
      if FLife = mlAlive then
        FEvents.Add(meBossWantsMinion);
    end;
  end;

  FFired := False;
  FAsleep := SentrySleeps or FDormant;
  // After a hold the aimed gun takes a whole interval to speak again
  if PilotHoldsGun then
    FTimeOfFire := 0
  else if FAsleep or FHeld or (FLane.Phase = lpEntering) then
    FTimeOfFire := FFireStart
  else if FCanShoot and (FLife = mlAlive) then
  begin
    Inc(FTimeOfFire);
    if FTimeOfFire = FFireEveryTicks then
    begin
      FireAt(ABullets);
      FTimeOfFire := 0;
      FFired := True;
    end;
  end;

  if (FLife = mlDying) and not DiesInScene then
  begin
    FCurrentSprite := FCurrentSprite + FDef.AnimFreq / 2;
    if FCurrentSprite > 8 then
    begin
      if FDef.Boss.EndsLevelOnDeath then
        FEvents.Add(meLevelComplete);
      FLife := mlDead;
      FStep := 0;
    end;
  end;

  if FLane.Phase in [lpEntering, lpLeaving] then
    MoveInLane
  else
    case FAction of
      maWalkLeft, maWalkRight, maStand:
        if (FLife <> mlDead) and not FDormant then
          MoveWalking
        else
          // A corpse does not walk, nor does a sleeper, but a deck that
          // left it must not leave it hanging
          FallIfUnsupported;
      maFalling:
        MoveFalling;
      maFlying:
        MoveFlying;
    end;
  EndWeather(ABullets);
  WreckIfCritical;
  TickSmoke;
  TickSparks;
  TickShort;
  TickDisc;
  TickHull;
  // After the disc has turned: the ports are where the frame shows them
  if (FPilot <> nil) and FPilot.PortsDue then
    FirePorts(ABullets);
end;

// Weather lives only while it falls: it bursts where it lands, and one
// that fell a sprite past the bottom of the screen is in the pit - gone,
// with nothing to blow up. So is what is left of a burst one the pit
// took: it would fall there for good.
procedure TMonster.EndWeather(const AEnemyBullets: TBurst);
begin
  if not FDef.Weather then
    Exit;
  if FY > ScreenHeight + SpriteSize then
  begin
    FLife := mlDead;
    FGone := True;
    Exit;
  end;
  if FLanded and (FLife = mlAlive) then
    Burst(AEnemyBullets);
end;

// Tank rage: below the threshold a cluster5 shooter doubles speed and
// fire rate - once, verbatim
procedure TMonster.EnrageTankIfLow;
begin
  if (FDef.Attack.Pattern = apStraightCluster5) and
     (FLives < TankRageLives) and not FEnraged then
  begin
    FEnraged := True;
    FStep := FStep * 2;
    FFireEveryTicks := Max(1, FFireEveryTicks div 2);
    FTimeOfFire := 1;
  end;
end;

procedure TMonster.ProcessBossThresholds(const AEnemyBullets: TBurst);
begin
  if FDef.Category <> mcBoss then
    Exit;

  if (FLives < FLivesBorn * 2 / 3) and not FHenshinSent then
  begin
    // Checking the event list here was the record-skip bug: the list
    // drains every tick, so each hit below 2/3 re-sent the henshin
    // and the EVOLUTION sting screamed on every bullet
    FHenshinSent := True;
    FEvents.Add(meHenshin);
  end;

  // One that rages in a scene goes there from its first row of lives
  if FDef.Boss.RageScene then
    Exit;
  if (FLives < FRageLives) and not FEnraged then
  begin
    // Verbatim '+20': the 'full' reference resets so the crosshair
    // thresholds track the rage phase, not the pre-rage health
    FLivesAll := FLives + 20;
    GoIntoRage(AEnemyBullets);
  end;
end;

procedure TMonster.GoIntoRage(const AEnemyBullets: TBurst);
const
  // The rage wave is the shared k/t fan wearing the 2008 rage numbers
  // (24x44, slow fragments) - the header's 'one template' claim holds
  RageWave: TFanShape = (Rows: 24; Cols: 44; BaseSpeed: 2; SpeedSpread: 2);
begin
  FEnraged := True;
  FStep := FStep * 2;
  FFireEveryTicks := Max(1, FFireEveryTicks div BossRageFireRate);
  FTimeOfFire := 1;
  FEvents.Add(meBossRage);
  AEnemyBullets.SpawnFan(FX, FY, RageWave);
end;

// Not a life of the second row goes with the shot that ends the first
procedure TMonster.StrikeDownFirstRow;
begin
  FLives := FRageLives;
  FRageStage := rsStruck;
  FGathered := 0;
  FWhirl := 0;
  FEvents.Add(meBossBreaks);
end;

function TMonster.Transforms: Boolean;
begin
  Result := (FRageStage <> rsWhole) and (FLife = mlAlive);
end;

// It hangs, its rim as the scene has it. What it smokes and sparks by itself goes
// out
procedure TMonster.TickTransforming;
begin
  FFired := False;
  TickSmoke;
  TickSparks;
  TickShort;
  TickDisc;
end;

procedure TMonster.Whirl(ASpinScale: Single);
begin
  FWhirl := ASpinScale;
end;

procedure TMonster.ShedShell;
begin
  if not Transforms then
    Exit;
  FRageStage := rsBare;
  if FDisc = nil then
    Exit;
  FDisc.Bare := True;
  FDisc.EyeLit := False;
end;

procedure TMonster.WakeEye;
begin
  if not Transforms then
    Exit;
  FRageStage := rsGathering;
  if FDisc <> nil then
    FDisc.EyeLit := True;
end;

procedure TMonster.Gather(AShare: Single);
begin
  FGathered := AShare;
end;

procedure TMonster.FinishTransforming(const AEnemyBullets: TBurst);
begin
  if not Transforms then
    Exit;
  FRageStage := rsWhole;
  FLivesAll := FRageLives;
  GoIntoRage(AEnemyBullets);
end;

procedure TMonster.BeginDying(const AEnemyBullets: TBurst);
const
  // Victory double fan verbatim: fast and slow fragments of the same
  // geometry fly together - the boss shatters in two tempos
  FastFragments: TFanShape =
    (Rows: 20; Cols: 44; BaseSpeed: 10; SpeedSpread: 2);
  SlowFragments: TFanShape =
    (Rows: 20; Cols: 44; BaseSpeed: 2; SpeedSpread: 2);
begin
  FLife := mlDying;
  if FDef.Movement.Kind = mkChaseHero then
    if FDirection then
      FAction := maWalkLeft
    else
      FAction := maWalkRight;
  FCurrentSprite := 1;
  FStep := Round(FStep / 3); // dying monsters slide; statics stay put
  FEvents.Add(meDied);

  if FDef.Boss.EndsLevelOnDeath and not FDef.Boss.DeathScene then
  begin
    AEnemyBullets.SpawnFan(FX, FY, FastFragments);
    AEnemyBullets.SpawnFan(FX, FY, SlowFragments);
  end;
end;

procedure TMonster.TakeDamage(AKnockDx, ALosses: Integer;
  const AEnemyBullets: TBurst);
begin
  FTicksSinceHit := 0;
  if Transforms then
    Exit;
  EnrageTankIfLow;
  ProcessBossThresholds(AEnemyBullets);

  // Verbatim magnitude (dx/2), rerouted through the collision oracle:
  // the single pre-check of 2008 let fast bullets shove pickups and
  // monsters INTO walls (bugfix queue item 12)
  // A boss in a maneuver holds its line: the wall oracle asks one row,
  // and a body between two rows would be shoved into the other one's
  // wall
  if not PilotBusy and not FDef.Anchored then
    ShoveX(Round(AKnockDx / 2));
  if FDef.Invulnerable then
    Exit;

  var Landed := ALosses;
  if FDamageWindow <> nil then
    Landed := FDamageWindow.Admit(ALosses);
  Dec(FLives, Landed);
  if FDef.Boss.RageScene and not FEnraged and (FLives <= FRageLives) then
  begin
    StrikeDownFirstRow;
    Exit;
  end;
  if (FLives < 1) and (FLife = mlAlive) then
    BeginDying(AEnemyBullets);
end;

procedure TMonster.Collect;
begin
  FLife := mlDead;
  FStep := 0;
  FEvents.Add(meDied);
end;

procedure TMonster.Burst(const AEnemyBullets: TBurst);
begin
  if FLife <> mlAlive then
    Exit;
  FLives := 0;
  BeginDying(AEnemyBullets);
  FEvents.Add(meBurst);
end;

procedure TMonster.Smite(const AEnemyBullets: TBurst);
begin
  if FLife <> mlAlive then
    Exit;
  FLives := 0;
  FTicksSinceHit := 0;
  BeginDying(AEnemyBullets);
end;

function TMonster.DiesInScene: Boolean;
begin
  Result := FDef.Boss.DeathScene and (FLife <> mlAlive);
end;

procedure TMonster.FinishScene;
begin
  if FLife <> mlDying then
    Exit;
  FLife := mlDead;
  FStep := 0;
  if FDef.Boss.EndsLevelOnDeath then
    FEvents.Add(meLevelComplete);
end;

function TMonster.StrayedOut: Boolean;
begin
  Result := (FX > PatrolRightLimit) or (FY > ScreenHeight);
end;

procedure TMonster.Reappear(AX, AY: Double);
begin
  FX := AX;
  FY := AY;
  FAcceleration := 0;
  FThrown := 0;
  FFallDriftX := 0;
  FAction := maFalling;
end;

procedure TMonster.Stand(AX, AY: Double; AFacesRight: Boolean);
begin
  FX := AX;
  FY := AY;
  FHullX := AX;
  FAcceleration := 0;
  FThrown := 0;
  FFallDriftX := 0;
  FDirection := AFacesRight;
  if FAction = maFlying then
    Exit;
  if FDirection then
    FAction := maWalkRight
  else
    FAction := maWalkLeft;
end;

procedure TMonster.Vanish;
begin
  FLife := mlDead;
  FStep := 0;
  FGone := True;
end;

// The deck carried it in RideDeck, but CarryX stops a body at the screen's
// edge: the rest of the deck's way is given here, or the loot would hang at
// the edge and drop off the deck going out from under it
procedure TMonster.RideBelt(AWay: Double);
begin
  var Deck := DeckUnderFeet;
  if Deck = nil then
    FX := FX + AWay
  else
    FX := FX + Deck.MotionX - FCarriedX;
  if FX + SpriteSize <= 0 then
    Vanish;
end;

function TMonster.DeckUnderFeet: TPad;
begin
  if (FAction in [maFlying, maFalling]) or not FDef.AffectedByGravity then
    Exit(nil);
  Result := FPads.DeckUnder(FScreen, FX + MonsterBound + DeckEdgeInset,
    FX + SpriteSize - MonsterBound - DeckEdgeInset, FY);
end;

// Asleep the eye is dark at once, with no ramp down: it never woke
procedure TMonster.SetDormant(AValue: Boolean);
begin
  FDormant := AValue;
  if not AValue then
    Exit;
  FAsleep := True;
  if FHull <> nil then
    FHull.Doze;
end;

procedure TMonster.HeadRandomly;
begin
  FDirection := Random(2) = 0;
  if not (FAction in [maWalkLeft, maWalkRight]) then
    Exit;
  if FDirection then
    FAction := maWalkRight
  else
    FAction := maWalkLeft;
end;

procedure TMonster.EnterFrom(ASide: TLaneSide);
begin
  FLane.Phase := lpEntering;
  case ASide of
    lsLeft:
      begin
        FX := -SpriteSize - MonsterBound;
        FLane.InsideX := SpriteSize;
        FAction := maWalkRight;
      end;
    lsRight:
      begin
        FX := ScreenWidth + MonsterBound;
        FLane.InsideX := ScreenWidth - 2 * SpriteSize;
        FAction := maWalkLeft;
      end;
  end;
  FDirection := ASide = lsLeft;
  FHullX := FX;
end;

procedure TMonster.Depart;
begin
  if FLife <> mlAlive then
    Exit;
  if not (FLane.Phase in [lpEntering, lpOnLane]) then
    Exit;

  FLane.Phase := lpLeaving;
  FLife := mlDead;
  FStep := 0;
  FCanShoot := False;
end;

function TMonster.Leaving: Boolean;
begin
  Result := FLane.Phase = lpLeaving;
end;

function TMonster.CameAlongLane: Boolean;
begin
  Result := FLane.Phase <> lpNone;
end;

procedure TMonster.Draw(const ASprites: TSpriteRenderer; AAlpha: Single);
var
  Frame: Integer;
begin
  if (FLane.Phase = lpGone) or FGone or DiesInScene then
    Exit;
  // A pickup that is not there is not drawn dying: the game draws what
  // becomes of it
  if (FDef.Category = mcPickup) and (FLife <> mlAlive) then
    Exit;
  if (FDisc <> nil) and (FLife = mlAlive) then
  begin
    FDisc.Draw(ASprites, AAlpha);
    Exit;
  end;
  var HullShows := (FLife = mlAlive) or Leaving;
  if (FHull <> nil) and HullShows then
  begin
    FHull.Draw(ASprites, HullStand, AAlpha);
    Exit;
  end;

  var DrawY := Round(FY) - SpriteSize;
  var Mirrored := FAction = maWalkRight; // 2008 art faces left

  case FLife of
    mlAlive:
      begin
        case FAction of
          maStand:
            Frame := 1;
          maFalling:
            Frame := 4;
        else
          Frame := EnsureRange(RoundHalfUp(FCurrentSprite), 1, 8);
        end;
        Mirrored := FacesRight;
        if FDef.Picture.Enabled then
          DrawPicture(ASprites, FAnim.Alive[Frame - 1], Mirrored, AAlpha)
        else
          ASprites.Draw(FAnim.Alive[Frame - 1], Round(FX), DrawY, Mirrored);
      end;

    mlDying:
      ASprites.Draw(FAnim.Death[EnsureRange(RoundHalfUp(FCurrentSprite), 1, 8) - 1],
        Round(FX), DrawY, Mirrored);

    mlDead:
      ASprites.Draw(FAnim.Death[7], Round(FX), DrawY, Mirrored);
  end;
end;

// ---------------------------------------------------------------------------
// TMonsterField
// ---------------------------------------------------------------------------

constructor TMonsterField.Create(const ARenderer: PSdlRenderer;
  const ARegistry: TMonsterRegistry; const ALevel: TLevel;
  const APads: TPadWorld; ADifficulty: TDifficulty; ALivesScale: Double);
begin
  inherited Create;
  FMonsters := TObjectList<TMonster>.Create(True);
  FAnimSets := TDictionary<string, TAnimSet>.Create;
  FSpriteSets := TObjectList<TSpriteSet>.Create(True);
  FSetCaches := TObjectList<TSpriteCache>.Create(True);
  FDiscArts := TObjectDictionary<string, TDiscArt>.Create([doOwnsValues]);
  FHullArts := TObjectDictionary<string, THullArt>.Create([doOwnsValues]);
  FRenderer := ARenderer;
  FRegistry := ARegistry;
  FLevel := ALevel;
  FPads := APads;
  FLivesScale := ALivesScale;
  CheckSpawnIds;

  for var Placement in ALevel.Entities do
  begin
    // The Doom skill-flag filter: an entity lists the grades it lives
    // on ("difficulty" in level JSON); the field is reborn on restart,
    // so a difficulty change lands here together with the lives scale
    if not (ADifficulty in Placement.Grades) then
      Continue;
    var Def := ARegistry.Find(Placement.MonsterId);
    FMonsters.Add(TMonster.Create(Def, AnimFor(Placement.SpriteList),
      DiscArtFor(Def), HullArtFor(Def), ALevel, APads, Placement,
      FLivesScale));
  end;
end;

function TMonsterField.SpawnFromSky(const AMonsterId: string;
  AScreen: Integer): TMonster;
begin
  // Row 0 is fully above the visible screen: the entry IS the fall
  Result := SpawnAt(AMonsterId, AScreen, Random(SkyColumns) + 1, 0);
end;

function TMonsterField.SpawnFromSkyOver(const AMonsterId: string;
  AScreen, AColumn: Integer): TMonster;
begin
  Result := SpawnAt(AMonsterId, AScreen, AColumn + 1, 0);
end;

procedure TMonsterField.SpawnOn(const AMonsterId: string;
  AScreen: Integer; AX, AY: Double);
begin
  // Born in a cell, as every monster is, then set on the point itself:
  // a cell may lie half a body aside, out of the contact box
  var Born := SpawnAt(AMonsterId, AScreen, 1, 1);
  Born.FX := AX;
  Born.FY := AY;
end;

function TMonsterField.SpawnStanding(const AMonsterId, ASpriteList: string;
  AScreen: Integer; AX, AY: Double; const ATag: string;
  AFacesRight: Boolean): TMonster;
var
  Placement: TEntityPlacement;
begin
  var Def := FRegistry.Find(AMonsterId);
  Placement := Default(TEntityPlacement);
  Placement.MonsterId := AMonsterId;
  Placement.Screen := AScreen;
  Placement.X := Round(AX / SpriteSize) + 1;
  Placement.Y := Round(AY / SpriteSize);
  Placement.SpriteList := ASpriteList;
  if Placement.SpriteList = '' then
    Placement.SpriteList := Def.SpriteList;
  Placement.Tag := ATag;
  Result := SpawnPlaced(Placement);
  Result.Stand(AX, AY, AFacesRight);
end;

// In the cells a level places its entities by
function TMonsterField.SpawnAt(const AMonsterId: string;
  AScreen, APlacementX, APlacementY: Integer): TMonster;
var
  Placement: TEntityPlacement;
begin
  var Def := FRegistry.Find(AMonsterId);
  Placement := Default(TEntityPlacement);
  Placement.MonsterId := AMonsterId;
  Placement.Screen := AScreen;
  Placement.X := APlacementX;
  Placement.Y := APlacementY;
  Placement.SpriteList := Def.SpriteList;
  // Whether AddMonstOnBoss1 scaled its minions is monst.pas knowledge
  // (the 2008 call took no multiplier) - scaled here for consistency.
  // TODO: verify against monst.pas (tracked: PORTING-NOTES)
  Result := SpawnPlaced(Placement);
end;

function TMonsterField.SpawnPlaced(const APlacement: TEntityPlacement): TMonster;
begin
  var Def := FRegistry.Find(APlacement.MonsterId);
  Result := TMonster.Create(Def, AnimFor(APlacement.SpriteList), DiscArtFor(Def),
    HullArtFor(Def), FLevel, FPads, APlacement, FLivesScale);
  FMonsters.Add(Result);
end;

// Find raises on an unknown id: a typo in an event or in the wave of a
// trial dies when the level starts, not when the body is let in
procedure TMonsterField.CheckSpawnIds;
begin
  for var Event in FLevel.Events do
    for var Action in Event.Actions do
      case Action.Kind of
        eaSpawn:
          FRegistry.Find(Action.Spawn.MonsterId);
        eaSkyFall:
          FRegistry.Find(Action.SkyFall.MonsterId);
      end;
  for var Placement in FLevel.Entities do
    if Placement.Triggers.HasFinale then
      FRegistry.Find(Placement.Triggers.Finale.MonsterId);
  for var Trigger in FLevel.ScreenTriggers do
    if Trigger.Triggers.HasFinale then
      FRegistry.Find(Trigger.Triggers.Finale.MonsterId);
  for var Scene in FLevel.Scenes do
    for var Cue in Scene.Cues + Scene.Aftermath do
    begin
      if Cue.Kind <> ckSpawn then
        Continue;
      var Def := FRegistry.Find(Cue.Monster);
      if (Cue.SpriteList = '') and (Def.SpriteList = '') then
        raise ELevelError.CreateFmt(SSceneSpawnNoArt,
          [FLevel.Id, Scene.Id, Cue.Monster]);
    end;
end;

function TMonsterField.SpawnInLane(const AOrders: TSpawnOrders;
  AScreen: Integer): TMonster;
begin
  var Def := FRegistry.Find(AOrders.MonsterId);
  var Placement := Default(TEntityPlacement);
  Placement.MonsterId := AOrders.MonsterId;
  Placement.Screen := AScreen;
  Placement.X := 1;
  Placement.Y := AOrders.Row + 1;
  Placement.SpriteList := AOrders.SpriteList;
  if Placement.SpriteList = '' then
    Placement.SpriteList := Def.SpriteList;
  Placement.Tag := AOrders.Tag;
  Result := SpawnPlaced(Placement);
  Result.EnterFrom(AOrders.Side);
end;

procedure TMonsterField.DepartGuests(AScreen: Integer);
begin
  for var Monster in FMonsters do
    if Monster.Screen = AScreen then
      Monster.Depart;
end;

function TMonsterField.CountAliveGuests(AScreen: Integer): Integer;
begin
  Result := 0;
  for var Monster in FMonsters do
    if (Monster.Screen = AScreen) and (Monster.Life = mlAlive) and
      Monster.CameAlongLane then
      Inc(Result);
end;

function TMonsterField.CountAliveOf(const AMonsterId: string;
  AScreen: Integer): Integer;
begin
  Result := 0;
  for var Monster in FMonsters do
    if (Monster.Screen = AScreen) and (Monster.Life = mlAlive) and
      (Monster.Def.Id = AMonsterId) then
      Inc(Result);
end;

function TMonsterField.ReturnSideStrays(const AMonsterId: string;
  AScreen: Integer): TArray<TMonster>;
begin
  Result := nil;
  for var Monster in FMonsters do
  begin
    if (Monster.Screen <> AScreen) or (Monster.Def.Id <> AMonsterId) then
      Continue;
    var OutOfSide := Monster.StrayedOut and (Monster.Y <= ScreenHeight);
    if (Monster.Life <> mlAlive) or not OutOfSide then
      Continue;
    Monster.Reappear(Random(SkyColumns) * SpriteSize, 0);
    Result := Result + [Monster];
  end;
end;

function TMonsterField.TryReturnPitStray(const AMonsterId: string;
  AScreen, APitColumn: Integer; out ABody: TMonster): Boolean;
const
  PitSpread = 2;
begin
  for var Monster in FMonsters do
  begin
    if (Monster.Screen <> AScreen) or (Monster.Def.Id <> AMonsterId) then
      Continue;
    if (Monster.Life <> mlAlive) or (Monster.Y <= ScreenHeight) then
      Continue;
    var Shift := Random(2 * PitSpread + 1) - PitSpread;
    var Column := EnsureRange(APitColumn + Shift, 0, SkyColumns - 1);
    Monster.Reappear(Column * SpriteSize, 0);
    ABody := Monster;
    Exit(True);
  end;
  ABody := nil;
  Result := False;
end;

function TMonsterField.AnyAliveTagged(const ATag: string): Boolean;
begin
  for var Monster in FMonsters do
    if (Monster.Life = mlAlive) and (Monster.Tag = ATag) then
      Exit(True);
  Result := False;
end;

// The mark is told for the normal grade and grows with the difficulty,
// as the lives it is compared with did at birth
function TMonsterField.AnyTaggedLivesBelow(const ATag: string;
  ALives: Integer): Boolean;
begin
  var Mark := ALives * FLivesScale;
  for var Monster in FMonsters do
    if (Monster.Life = mlAlive) and (Monster.Tag = ATag) and
      (Monster.Lives < Mark) then
      Exit(True);
  Result := False;
end;

function TMonsterField.AnyTaggedEnraged(const ATag: string): Boolean;
begin
  for var Monster in FMonsters do
    if (Monster.Life = mlAlive) and Monster.Enraged and
      (Monster.Tag = ATag) then
      Exit(True);
  Result := False;
end;

function TMonsterField.FirstAliveTagged(const ATag: string): TMonster;
begin
  for var Monster in FMonsters do
    if (Monster.Life = mlAlive) and (Monster.Tag = ATag) then
      Exit(Monster);
  Result := nil;
end;

function TMonsterField.FirstTagged(const ATag: string): TMonster;
begin
  for var Monster in FMonsters do
    if Monster.Tag = ATag then
      Exit(Monster);
  Result := nil;
end;

procedure TMonsterField.SetTaggedTactics(const ATag: string;
  ATactics: TPilotTactics);
begin
  for var Monster in FMonsters do
    if Monster.Tag = ATag then
      Monster.SetTactics(ATactics);
end;

procedure TMonsterField.HoldTagged(const ATag: string; AHeld: Boolean);
begin
  for var Monster in FMonsters do
    if Monster.Tag = ATag then
      Monster.Held := AHeld;
end;

procedure TMonsterField.SmiteTagged(const ATag: string;
  const AEnemyBullets: TBurst);
begin
  for var Monster in FMonsters do
    if Monster.Tag = ATag then
      Monster.Smite(AEnemyBullets);
end;

procedure TMonsterField.ReleaseTagged(const ATag: string);
begin
  for var Monster in FMonsters do
    if Monster.Tag = ATag then
    begin
      Monster.Held := False;
      Monster.Dormant := False;
    end;
end;

procedure TMonsterField.RemoveTagged(const ATag: string);
begin
  for var Monster in FMonsters do
    if Monster.Tag = ATag then
      Monster.Vanish;
end;

procedure TMonsterField.TickHeld(AScreen: Integer);
begin
  for var Monster in FMonsters do
    if Monster.Screen = AScreen then
      Monster.AgeHit;
end;

procedure TMonsterField.Tick(AScreen, AHeroX, AHeroY: Integer;
  const ABullets: TBurst);
begin
  for var Monster in FMonsters do
    if Monster.Screen = AScreen then
      Monster.Tick(AHeroX, AHeroY, ABullets);
end;

// A medkit or a weapon that is still there: drawn over the corpses
function IsLoot(const AMonster: TMonster): Boolean;
begin
  Result := (AMonster.Def.Category = mcPickup) and (AMonster.Life = mlAlive);
end;

procedure TMonsterField.CarryLoot(AScreen: Integer; AWay: Double);
begin
  for var Monster in FMonsters do
    if (Monster.Screen = AScreen) and IsLoot(Monster) then
      Monster.RideBelt(AWay);
end;

procedure TMonsterField.Draw(const ASprites: TSpriteRenderer;
  AScreen: Integer; AAlpha: Single);
begin
  for var LootPass in [False, True] do
    for var Monster in FMonsters do
    begin
      if (Monster.Screen <> AScreen) or (IsLoot(Monster) <> LootPass) then
        Continue;
      ASprites.FineX := Monster.DeckSlide(AAlpha);
      ASprites.FineY := Monster.DeckLift(AAlpha);
      Monster.Draw(ASprites, AAlpha);
    end;
  ASprites.FineX := 0;
  ASprites.FineY := 0;
end;

procedure TMonsterField.DrawSmoke(const ACanvas: TDynamicCanvas;
  AScreen: Integer; AOrigin: TSdlPoint; AAlpha: Single);
begin
  for var Monster in FMonsters do
    if Monster.Screen = AScreen then
      Monster.DrawSmoke(ACanvas, AOrigin, AAlpha);
end;

procedure TMonsterField.DrawSparks(const ACanvas: TDynamicCanvas;
  AScreen: Integer; AOrigin: TSdlPoint; AAlpha: Single);
begin
  for var Monster in FMonsters do
    if Monster.Screen = AScreen then
      Monster.DrawSparks(ACanvas, AOrigin, AAlpha);
end;

destructor TMonsterField.Destroy;
begin
  // Monsters before the disc and hull art they draw with
  FMonsters.Free;
  FHullArts.Free;
  FDiscArts.Free;
  FAnimSets.Free;
  // Caches before sets: a cache holds no set resources at destroy time,
  // but the reading order of the living pair was cache -> set, and the
  // teardown mirrors it.
  FSetCaches.Free;
  FSpriteSets.Free;
  inherited;
end;

// AMnsName is still the 2008 spelling from monsters.json ('gravel.mns');
// the stem names the set. Renaming the field is a data change and waits
// for its own step.
function TMonsterField.AnimFor(const AMnsName: string): TAnimSet;
begin
  if FAnimSets.TryGetValue(AMnsName, Result) then
    Exit;

  // 'set:name' - a set of several monsters, this one's frames in its
  // sequences name.alive and name.death
  var SetName := ChangeFileExt(AMnsName, '');
  var Prefix := '';
  var Split := Pos(SetQualifier, AMnsName);
  if Split > 0 then
  begin
    SetName := Copy(AMnsName, 1, Split - 1);
    Prefix := Copy(AMnsName, Split + 1, Length(AMnsName)) + '.';
  end;
  var SpriteSet := TSpriteSet.Create(SpriteSetsDir + SetName + '.mset');
  FSpriteSets.Add(SpriteSet);

  var Cache := TSpriteCache.Create(FRenderer);
  Cache.AttachSpriteSet(SpriteSet);
  Cache.ExpectDenseArtAbove(Frame2008Side);
  FSetCaches.Add(Cache);

  Result := LoadAnimSet(Cache, SpriteSet, Prefix);
  FAnimSets.Add(AMnsName, Result);
end;

function TMonsterField.DiscArtFor(const ADef: TMonsterDef): TDiscArt;
begin
  if not ADef.Disc.Enabled then
    Exit(nil);
  if FDiscArts.TryGetValue(ADef.Disc.SetName, Result) then
    Exit;
  Result := TDiscArt.Create(FRenderer, ADef.Disc.SetName);
  FDiscArts.Add(ADef.Disc.SetName, Result);
end;

function TMonsterField.HullArtFor(const ADef: TMonsterDef): THullArt;
begin
  if not ADef.Hull.Enabled then
    Exit(nil);
  if FHullArts.TryGetValue(ADef.Hull.SetName, Result) then
    Exit;
  Result := THullArt.Create(FRenderer, ADef.Hull);
  FHullArts.Add(ADef.Hull.SetName, Result);
end;

end.
