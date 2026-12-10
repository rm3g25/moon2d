{
  Hero - the player, ported line-for-line from the release hero.pas.

  The game thinks in the screen units of Game.Space (SetMaxC of 2008);
  a grid cell is 32 units, the hero is exactly one cell. All original
  constants (bound=8, step=2, jump start 8, gravity step/14, landing
  snap y+16) transfer unchanged.

  Facing follows the MOUSE, not the walk direction: MouseX > x+16
  mirrors the sprite, so retreating fire produces the original's
  trademark moonwalk. Walking away from the cursor plays the walk
  cycle backwards (frame 9-Round(CurrentSprite)) - kept verbatim.

  The arm and the gun are separate sprites rotated toward the cursor
  (weapon.pas TWeapon.Put); angle math is a straight translation of
  SetWeaponAngle. SDL rotates clockwise where OpenGL rotated counter-
  clockwise: AngleSign compensates - if the arm mirrors the cursor
  vertically on the first run, flip that constant.

  Skin set (hero.mset): 24 frames as walk + death + henshin, in that
  order - 1..8 walk, 9..16 death, 17..24 ice form (FORM=1 adds +16 to
  every frame index, which is why the sequences concatenate rather than
  being asked for by name at the point of use).

  Pads (Levels.Pads, a 2026 addition) are ground the grid does not know:
  a deck holds the hero from above only. The 2008 oracles go on asking
  the grid; the floor half of the ledge check also asks for a deck under
  the hero's middle, a fall lands on a deck the feet came down onto, and
  Down drops through the deck underfoot. A deck that travels takes the
  feet along before the tick, and one rising into still feet picks them
  up.

  Held (the henshin's beam), he is the game's to place: the controls,
  the deck under him and his own weight are out of it; only his arm
  follows the cursor and his gun cools down.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Hero;
{$I ..\Moon2D.inc}

interface

uses
  System.SysUtils, System.Math,
  Sdl2.Core, Render.Sprites, Sprites.Sets, Game.Space, Levels.Defs, Bullets,
  Pads.World;

const
  HeroSize = 32;
  // The hero's 1..24: walk, then death, then the transformed frames
  HeroFrameSequences: array [0..2] of string = ('walk', 'death', 'henshin');
  // The weapon type of the Duplet, the double-barrel of level 2: types 0..4
  // are the 2008 guns
  DupletWeapon = 5;
  // The orb launcher, the moon form's weapon of the arena 3 fight
  OrbLauncherWeapon = 6;

type
  // What Draw puts on the screen this tick
  THeroPose = record
    Frame: Integer; // 1..24
    Texture: PSdlTexture;
    Left, Top: Integer; // the picture's corner, screen units
    Mirrored: Boolean;
  end;

  THeroAction = (haStand, haWalkLeft, haWalkRight, haJump, haJumpLeft,
    haJumpRight, haFall, haFallLeft, haFallRight);

  THeroCommand = (hcGoLeft, hcGoRight, hcStopLeft, hcStopRight,
    hcJump, hcStopJump, hcDrop);

  THeroForm = (hfNormal, hfIce, hfMoon);

  // A gun put away while another is in his hands: what ApplyWeaponPickup
  // takes
  TStowedGun = record
    Held: Boolean;
    WeaponType: Integer;
    FireCooldown: Integer;
    BulletSpeed: Integer;
    BulletGravity: Integer;
  end;

  // Pending side intent when the way is blocked, executed once the
  // barrier clears ('ExtraInstruction' of the original).
  TPendingSide = (psNone, psLeft, psRight);

  THero = class
  private
    FLevel: TLevel;
    FPads: TPadWorld;
    // The deck the feet are dropping through, until they are under it
    FDropFrom: TPad;
    // The deck under the feet as the last tick left them; only asked
    // whether there was one
    FRidden: TPad;
    // Weapon-4 muzzle geometry (see the comment in Create); fields so
    // the DEBUGKEYS NumPad tuner can move them live
    FMinigunBaseX: Double;
    FMinigunBaseY: Double;
    FMinigunMuzzleLen: Double;
    FCache: TSpriteCache; // rooted at heroes\
    FWeaponCache: TSpriteCache; // rooted at weapon\
    // Sets are owned here when present; nil means the folder era.
    FSkinSet: TSpriteSet;
    FWeaponSet: TSpriteSet;
    // The level's own hero; not Custom - the game's
    FLook: THeroLook;
    // How far under the feet line the frame's bottom stands
    FSink: Integer;
    FFrames: array [1..24] of PSdlTexture;
    // The same frames in black and white, the contrast raised: the moon
    // form's look till the hero is drawn anew
    FMonoFrames: array [1..24] of PSdlTexture;
    FWeaponFrames: array [1..7] of PSdlTexture;
    // The Duplet in the hands: dense art with its own alpha, in a cache
    // of its own
    FDupletCache: TSpriteCache;
    FDupletSet: TSpriteSet;
    FDupletHeld: PSdlTexture;
    // The orb launcher in the hands, as the Duplet
    FOrbLauncherCache: TSpriteCache;
    FOrbLauncherSet: TSpriteSet;
    FOrbLauncherHeld: PSdlTexture;
    FStowed: TStowedGun;
    // Ticks left of a throw, with the controls out of his hands
    FThrownTicks: Integer;
    // A fling's own way across, units a tick, till he lands
    FFlingWay: Double;
    FHeld: Boolean;

    FAction: THeroAction;
    FDirection: Boolean; // walk direction, True = right ('direction' of 2008)
    FPending: TPendingSide;
    FForm: THeroForm;
    FX, FY: Double;         // game units; Y is the FEET line, as in 2008
    FScreen: Integer;       // 1-based
    FCurrentSprite: Double; // walk frame 1..8, advances by 0.5 per tick
    FAcceleration: Double;
    FMouseX, FMouseY: Integer; // game units
    FCrossDX, FCrossDY: Integer; // crosshair calibration offsets
    FWeaponAngle: Double;
    FWeaponType: Integer;   // 0..4 -> gun sprite index typ+3
    // Weapon state, verbatim TWeapon: pistol = create(...,15,10,1)
    FBullets: TBurst;
    FFireCooldown: Integer;   // 'Freq': ticks between shots
    FBulletSpeed: Integer;
    FBulletGravity: Integer;  // 'influence'
    FTimeOfFire: Integer;
    FMinigunUpDown: Boolean;
    FDead: Boolean;
    FCorpseSettled: Boolean; // gravity releases the body exactly once
    FDeathFrame: Double;
    FDeathFacingRight: Boolean;

    function OpenFrames(const ACache: TSpriteCache;
      out ASpriteSet: TSpriteSet; const ASetName: string;
      const ASequences: array of string;
      ACount: Integer): TArray<PSdlTexture>;
    procedure BuildMonoFrames(ARenderer: PSdlRenderer);
    // The arm and the guns out of the level's set, its gun in his hands
    procedure WearLook;
    function FrameTexture(AFrame: Integer): PSdlTexture;
    procedure SetWeaponAngle;
    // The arm after the cursor, the cooldown of the gun
    procedure TickGun;
    // --- verbatim ports of the 2008 collision oracles ---
    function Solid(ACol, ARow: Integer): Boolean; // 1-based, like WhatTheSprite
    // Snaps the feet to the top of the cell below - shared by the fall
    // landings in Tick and by SetY's on-ground teleports
    procedure LandExactly;
    // Is the row just BELOW the feet line solid at the foot columns?
    // The landing question - see SettleOnGround for why CanIGoDown
    // cannot answer it.
    function GroundUnderFeet: Boolean;
    function CellOfX(APixel: Integer): Integer;   // PixelToSpriteX
    function CellOfY(APixel: Integer): Integer;   // PixelToSpriteY
    // A 32-unit span can straddle two grid cells; these return both
    // edges (equal when the span is cell-aligned). BelongToX/YSprite of 2008.
    procedure CellsOfX(APixel: Integer; out ALeftCell, ARightCell: Integer);
    procedure CellsOfY(APixel: Integer; out ATopCell, ABottomCell: Integer);
    function CanIGoLeft: Boolean;
    function CanIGoRight: Boolean;
    // Side-effect-free wall probes for external shoves: the wall half of
    // CanIGoLeft/CanIGoRight geometry, WITHOUT the ledge check that
    // starts a fall and WITHOUT the FY<32 top-of-screen pass. A shove
    // must never end inside a wall - unlike a jump arc, which that pass
    // exists to serve.
    function WallBlocksLeft: Boolean;
    function WallBlocksRight: Boolean;
    function CanIGoUp: Boolean;
    function CanIGoDown: Boolean;
    function CanIFlyLeft: Boolean;
    function CanIFlyRight: Boolean;
    procedure DrawWeapon(const ASprites: TSpriteRenderer;
      AMouseRight: Boolean);
    function FacingMouseRight: Boolean;
    // A throw's jump, the controls out of his hands for ALockTicks; False
    // for the dead or one still flying
    function BeginThrow(ASide: Integer; ABoost: Double;
      ALockTicks: Integer): Boolean;
    // --- shared formulas of OurHero.Timer, extracted verbatim ---
    procedure AdvanceWalkFrame;
    procedure FallOneTick;
    procedure RiseOneTick(ANextFall: THeroAction);
    procedure BumpCeiling(ANextFall: THeroAction);
    procedure BeginJumpBoost;
    procedure StandAfterFall;
    // --- pads ---
    function LandOnDeck(APrevY: Double): Boolean;
    procedure DropThroughDeck;
    procedure RideDeck;
    function SinkTo(ADeckTop: Double): Boolean;
    procedure LoseDeck;
    procedure TickMotion;
    procedure CarryX(AWay: Double);
    // --- the Duplet ---
    procedure FireDuplet(const ASpawn: TSdlFPoint; ABaseAngle: Integer);
    // --- the orb launcher ---
    procedure FireOrb(const ASpawn: TSdlFPoint; ABaseAngle: Integer);
  public
    constructor Create(const ARenderer: PSdlRenderer; const ALevel: TLevel;
      const APads: TPadWorld);
    destructor Destroy; override;

    procedure Command(ACmd: THeroCommand);
    // One logic tick, verbatim OurHero.Timer (33 Hz - the REAL rate
    // of the 2008 20 ms timer, see PORTING-NOTES)
    procedure Tick;
    // Put somewhere new - through a door: standing or walking with
    // neither a deck nor ground under his feet, he falls the way he was
    // going
    procedure LookDown;
    // Verbatim TWeapon.Fire: fires only when the cooldown has fully
    // elapsed; patterns per weapon type (0 pistol, 1 shotgun x5,
    // 2 grenade cloud x22, 3 chain x3, 4 minigun with alternating
    // side shots; 5 the Duplet, two barrels of red shot, and 6 the orb
    // launcher, one black orb, neither of 2008). Poll while LMB is held, like
    // everything in 2008.
    // True when a shot actually left the barrel - the caller barks the
    // weapon sound then; held triggers on cooldown fire nothing
    function Fire: Boolean;
    procedure Draw(const ASprites: TSpriteRenderer);
    // The arm and the gun alone, for a body that is drawn some other way
    procedure DrawArm(const ASprites: TSpriteRenderer);
    // AFrame 1..4: normal / green (healthy target) / yellow / red -
    // the smart cursor of 2008 (VidKursora thresholds 2/3 and 1/3).
    procedure DrawCrosshair(const ASprites: TSpriteRenderer;
      AFrame: Integer);
    procedure SetMouse(AGameX, AGameY: Integer);
    procedure PlaceAtCell(ACellX, ACellY: Integer);
    // Screen transition: X changes, Y and momentum survive the border.
    procedure SetScreenX(AX: Double);
    // Pushed by the world (monster contact): moves unit by unit and
    // stops at the first wall - the hero cannot be shoved into geometry.
    // Pushed off the edge of a deck, he falls.
    procedure ShoveX(ADeltaX: Integer);
    // Thrown off a machine he touched: up and to the side of ASide (below 0
    // to the left, 0 straight up), as a jump, the controls out of his hands
    // for a moment. Nothing for the dead, nor for one still flying from the
    // last throw.
    procedure Throw(ASide: Integer);
    // Thrown high and far toward ASide, over the Ram's hull: a throw that
    // climbs about 150 units and carries him across AWay units a tick on
    // top of his own way till he lands. As Throw, nothing for the dead or
    // one still flying.
    procedure Fling(ASide: Integer; AWay: Double);
    // Knocked off a hull hanging over him: his rise is cut and he drops,
    // carried KnockWay units a tick toward ASide (0 - straight down) till
    // he lands, the controls out of his hands for a moment. As Throw,
    // nothing for the dead or one still flying.
    procedure Knock(ASide: Integer); overload;
    // As Knock, carried AWay units a tick toward ASide: a harder blow
    procedure Knock(ASide: Integer; AWay: Double); overload;
    // The road of a chase has slid AWay under him, below 0 to the left:
    // on the floor and in the air he goes with it, as far as no wall
    // stops him; standing on a deck, the deck carries him
    procedure RideBelt(AWay: Double);
    // Caught where he is, in the air or not: from now on he goes where
    // HoldAt puts him, as a hanging figure, and nothing else moves him
    procedure Hold;
    // His left edge and his feet line; nothing unless held
    procedure HoldAt(AX, AY: Double);
    // Let go: standing where there is ground under him, falling where
    // there is none. Nothing unless held
    procedure Release;
    // On his way up or down
    function InAir: Boolean;
    procedure SetY(AY: Double);
    // The deck under the hero's middle; nil when there is none
    function DeckUnderFeet: TPad;
    // Units down the picture is drawn: the bob and the sag of the deck
    // underfoot, which the feet do not feel, and its heel where he
    // stands; AAlpha as the deck's Lift
    function DeckLift(AAlpha: Single): Single;
    // Units across the picture is drawn past his whole unit on a deck: the
    // fraction of a unit he stands past it and the deck's Glide, AAlpha as
    // the deck's - he goes with a deck on the move between the ticks
    function DeckSlide(AAlpha: Single): Single;
    function Pose: THeroPose;
    // DEBUGKEYS live tuner for the weapon-4 muzzle (NumPad, values in
    // the window caption - same workflow as the crosshair calibration)
    procedure NudgeMinigun(ADeltaX, ADeltaY, ADeltaLen: Integer);
    // Decides stand-vs-fall after a teleport. Call it once more after
    // a heroX relocation: paired heroY+heroX triggers pass through an
    // intermediate position where any ground verdict is meaningless.
    procedure SettleOnGround;
    procedure ApplyWeaponPickup(AType, ACooldown, ASpeed, AGravity: Integer);
    // The gun he holds is put away, to come back with UnstowGun: the
    // next pickup takes its place for a while
    procedure StowGun;
    // The gun put away comes back into his hands; nothing when none is
    procedure UnstowGun;
    procedure Kill;   // death animation starts; Tick keeps advancing it
    procedure Revive; // full reset for a level restart

    property X: Double read FX;
    property Y: Double read FY;
    property Screen: Integer read FScreen write FScreen;
    property Action: THeroAction read FAction;
    property Bullets: TBurst read FBullets;
    property MinigunBaseX: Double read FMinigunBaseX;
    property MinigunBaseY: Double read FMinigunBaseY;
    property MinigunMuzzleLen: Double read FMinigunMuzzleLen;
    property CrossDX: Integer read FCrossDX write FCrossDX;
    property CrossDY: Integer read FCrossDY write FCrossDY;
    property WeaponType: Integer read FWeaponType;
    property Dead: Boolean read FDead;
    property Held: Boolean read FHeld;
    property HeroForm: THeroForm read FForm write FForm;
    property SkinSet: TSpriteSet read FSkinSet;
  end;

// The most empty cells a jump of the hero crosses sideways to land on a
// deck ARise rows up (down when below zero), a jump made without hunting
// for the pixel; -1 when no jump makes it. From the arc of Tick itself.
function JumpReach(ARise: Integer): Integer;

implementation

uses
  Render.Monochrome;

// Delphi Round is banker's: Round(2.5)=2 but Round(3.5)=4, which made
// the walk cycle stutter (frames shown 1 or 3 ticks apart). Half-up
// gives every frame exactly two ticks - the one deliberate improvement
// over 2008, which stuttered the same way.
function RoundHalfUp(AValue: Double): Integer;
begin
  Result := Trunc(AValue + 0.5);
end;

resourcestring
  SSetFrameCount =
    'Set "%s" sequences must supply exactly %d frames, got %d';

const
  DupletSetName = 'duplet';
  DupletHeldSprite = 'held';
  // The held frame's square, units: the gun is 32 long, twice a 2008 gun,
  // and sticks out of the fist
  DupletHeldSide = 48;
  OrbLauncherSetName = 'orblauncher';
  OrbLauncherHeldSprite = 'held';
  // The held frame's square, units: the gun is 16 long, its grip far back,
  // so most of it sticks out ahead of the fist
  OrbLauncherHeldSide = 32;

const
  HeroSetName = 'hero';
  WeaponFramesSequence = 'frames';

const
  // Original constants, names preserved for archaeology
  JumpDel = 6;       // jump deceleration divisor (bigger = floatier)
  StartUscor = 4;    // initial jump boost multiplier
  Removal = 3;       // sprite draw offset down
  Shift = -6;        // weapon anchor offset Y
  ShiftX = -4;       // weapon anchor offset X
  Bound = 8;         // transparent margin of the hero sprite
  Step = 2.0;        // 'Shag'
  WalkFrameAdvance = 0.5; // 5 * HeroFreq(0.1) per tick
  Gravity = Step / 14;     // per-tick fall acceleration, verbatim
  CeilingBumpDivisor = 6;  // head bump keeps 1/6 of the boost (a bare 6
                           // in 2008 - same digit as JumpDel, presumed
                           // coincidence, kept separate)
  IceJumpBoost = 1.25;     // the 'прыжок +25%' perk of the ice form
  // The arena of the moon form asks for no high jump; a higher one would
  // reach the hull hanging over him
  MoonJumpBoost = 1.15;
  // In 3.0 the moon form wears the ice form's skin
  SuitForms = [hfIce, hfMoon];
  // A stopgap till the hero is drawn anew: the forms drawn in black and
  // white, their contrast this many times the frames'
  MonochromeForms = [hfMoon];
  MonochromeContrast = 1.6;
  // A throw climbs about 75 units - over a low pad from the floor, under
  // the 100 of a jump - and takes the controls for its first 14 ticks:
  // the jump key the player does not hold would cut its rise short
  ThrowBoost = 7.0;
  ThrowLockTicks = 14;
  // Over a hull 128 tall: the rise of a boost climbs about 1.5 times its
  // square, and the controls stay out of his hands for the whole rise
  FlingBoost = 10.0;
  FlingLockTicks = 30;
  // A knock off a hanging hull: under a cell aside over a fall from the top
  // of a jump - he stays on a barge's deck from anywhere but its very edge
  KnockWay = 0.75;
  KnockLockTicks = 10;
  DeathFrameAdvance = 0.6; // frames 9 -> 16 in ~12 ticks
  // Left of this the one-way door of 2008 puts him back after every tick
  LeftDoorStop = 2;

  // SDL rotates clockwise, the OpenGL original counter-clockwise.
  // Confirmed on screen: the sign must flip. Barrel offsets keep the
  // ORIGINAL angle sign - they are pixel-space math, untouched by this.
  AngleSign = -1;

// One tick of the rise of 2008: up by the boost, the boost spent. False
// once the arc has peaked: the rise hands over to the fall.
function RiseStep(var AY, AAcceleration: Double): Boolean;
begin
  AY := AY - Round(AAcceleration);
  Result := AAcceleration > 0;
  if Result then
    AAcceleration := AAcceleration - Step / JumpDel;
end;

// One tick of the fall of 2008
procedure FallStep(var AY, AAcceleration: Double);
begin
  AY := AY + Round(AAcceleration);
  AAcceleration := AAcceleration + Gravity;
end;

function JumpReach(ARise: Integer): Integer;
const
  // The middle of the hero a Bound inside the deck he leaves and the one
  // he lands on, the peak of the arc a Bound over the deck
  Margin = Bound;
var
  Y, Acceleration, Peak: Double;
begin
  var DeckY := -ARise * TileSize;
  Y := 0;
  Acceleration := Step * StartUscor;
  Peak := 0;
  var Rising := True;
  var Ticks := 0;
  while Y <= ScreenHeight do
  begin
    var PrevY := Y;
    Inc(Ticks);
    if Rising then
      Rising := RiseStep(Y, Acceleration)
    else
      FallStep(Y, Acceleration);
    Peak := Min(Peak, Y);
    // As LandOnDeck: a fall whose feet came down onto the deck
    var Lands := not Rising and (PrevY <= DeckY) and (Y >= DeckY);
    if not Lands then
      Continue;
    if Peak > DeckY - Margin then
      Exit(-1);
    Exit(Trunc((Ticks * Step - 2 * Margin) / TileSize));
  end;
  Result := -1;
end;

// ---------------------------------------------------------------------------
// Construction
// ---------------------------------------------------------------------------

// Reads a sprite-list file (one texture name per line, trailing blanks
// tolerated) and hands each texture to AStore by 1-based index.
// The set's sequences, concatenated in the order given, must add up to
// exactly ACount frames: the arrays they fill are the fixed-size 2008
// contract, and a set that supplies the wrong number is a broken set.
function ReadSetFrames(const ACache: TSpriteCache;
  const ASpriteSet: TSpriteSet; const ASequences: array of string;
  ACount: Integer): TArray<PSdlTexture>;
begin
  Result := [];
  for var Sequence in ASequences do
    for var Frame in ASpriteSet.SequenceFrames(Sequence) do
      Result := Result + [ACache.Get(Frame)];

  if Length(Result) <> ACount then
    raise ESpriteError.CreateFmt(SSetFrameCount,
      [ASpriteSet.Id, ACount, Length(Result)]);
end;

// The frame arrays are 1-based static arrays; an open array parameter
// indexes from zero regardless, which is why the copy lives in one
// place instead of at every call site.
procedure StoreFrames(var ATarget: array of PSdlTexture;
  const ASource: TArray<PSdlTexture>);
begin
  for var i := 0 to High(ATarget) do
    ATarget[i] := ASource[i];
end;

// Opens a set, attaches it to the cache and reads one flat frame array
// out of it. ASpriteSet receives the set; the hero frees it.
function THero.OpenFrames(const ACache: TSpriteCache;
  out ASpriteSet: TSpriteSet; const ASetName: string;
  const ASequences: array of string;
  ACount: Integer): TArray<PSdlTexture>;
begin
  ASpriteSet := TSpriteSet.Create(SpriteSetsDir + ASetName + '.mset');
  ACache.AttachSpriteSet(ASpriteSet);
  Result := ReadSetFrames(ACache, ASpriteSet, ASequences, ACount);
end;

constructor THero.Create(const ARenderer: PSdlRenderer;
  const ALevel: TLevel; const APads: TPadWorld);
begin
  inherited Create;
  FLevel := ALevel;
  FPads := APads;
  FCache := TSpriteCache.Create(ARenderer);
  FWeaponCache := TSpriteCache.Create(ARenderer);

  FAction := haStand;
  FDirection := True; // hero looks forward at birth, as in 2008
  FForm := hfNormal;
  FScreen := 1;
  FCurrentSprite := 1;
  FDeathFrame := 9;
  FWeaponType := 0;
  // Weapon-4 muzzle: the verbatim spawn (x+16, y+8) sits at the grip -
  // visibly wrong for the minigun's wide fan. Values tuned live via
  // the NumPad tuner and confirmed on screen (review round six): only
  // X moved from the eyeballed 20, Y stayed the verbatim barrel line.
  FMinigunBaseX := 6;
  FMinigunBaseY := 8;
  FMinigunMuzzleLen := 26;
  FCrossDX := 9;  // FINAL: measured by the player against the live
  FCrossDY := 10; // cursor (NumPad tuner, 2026-07-12). Do not theorize.
  FLook := ALevel.HeroLook;
  FSink := Removal;
  var SkinName := HeroSetName;
  var ShotSetName := WeaponSetName;
  if FLook.Custom then
  begin
    SkinName := FLook.SetName;
    ShotSetName := FLook.SetName;
    FSink := FLook.Sink;
  end;
  FBullets := TBurst.Create(ARenderer, 'bullet', ShotSetName);
  FFireCooldown := 15;  // pistol: TWeapon.create('default.txt','bullet',15,10,1)
  FBulletSpeed := 10;
  FBulletGravity := 1;
  PlaceAtCell(1, 11); // original start: SpriteToPixelX(1), SpriteToPixelY(11)

  FDupletCache := TSpriteCache.Create(ARenderer);
  FDupletCache.DisableColorKey;
  FDupletCache.EnableLinearFilter;
  FDupletSet := TSpriteSet.Create(SpriteSetsDir + DupletSetName + '.mset');
  FDupletCache.AttachSpriteSet(FDupletSet);
  FDupletHeld := FDupletCache.Get(DupletHeldSprite);

  FOrbLauncherCache := TSpriteCache.Create(ARenderer);
  FOrbLauncherCache.DisableColorKey;
  FOrbLauncherCache.EnableLinearFilter;
  FOrbLauncherSet := TSpriteSet.Create(SpriteSetsDir + OrbLauncherSetName + '.mset');
  FOrbLauncherCache.AttachSpriteSet(FOrbLauncherSet);
  FOrbLauncherHeld := FOrbLauncherCache.Get(OrbLauncherHeldSprite);

  // The hero's 1..24 is walk, then death, then the transformed frames -
  // named here rather than counted, as the 2008 list required.
  StoreFrames(FFrames, OpenFrames(FCache, FSkinSet, SkinName,
    HeroFrameSequences, Length(FFrames)));
  StoreFrames(FWeaponFrames, OpenFrames(FWeaponCache, FWeaponSet,
    WeaponSetName, [WeaponFramesSequence], Length(FWeaponFrames)));
  if FLook.Custom then
    WearLook;
  BuildMonoFrames(ARenderer);
end;

// The crosshair stays the game's: its set is attached already, and the
// names of the level's arm are not in it
procedure THero.WearLook;
begin
  FWeaponCache.AttachSpriteSet(FSkinSet);
  StoreFrames(FWeaponFrames, ReadSetFrames(FWeaponCache, FSkinSet,
    [WeaponFramesSequence], Length(FWeaponFrames)));

  var Gun := FLook.Gun;
  if Gun.Given then
    ApplyWeaponPickup(Gun.WeaponType, Gun.FireCooldown, Gun.BulletSpeed,
      Gun.BulletGravity);
end;

procedure THero.BuildMonoFrames(ARenderer: PSdlRenderer);
begin
  var Names: TArray<string> := [];
  for var Sequence in HeroFrameSequences do
    Names := Names + FSkinSet.SequenceFrames(Sequence);
  for var i := Low(FMonoFrames) to High(FMonoFrames) do
    FMonoFrames[i] := CreateMonochromeTexture(ARenderer, FSkinSet,
      Names[i - Low(FMonoFrames)], MonochromeContrast);
end;

function THero.FrameTexture(AFrame: Integer): PSdlTexture;
begin
  if FForm in MonochromeForms then
    Exit(FMonoFrames[AFrame]);
  Result := FFrames[AFrame];
end;

destructor THero.Destroy;
begin
  for var Texture in FMonoFrames do
    if Texture <> nil then
      SDL_DestroyTexture(Texture);
  FBullets.Free;
  // Caches before the sets they read from, mirroring the living order.
  FOrbLauncherCache.Free;
  FDupletCache.Free;
  FWeaponCache.Free;
  FCache.Free;
  FOrbLauncherSet.Free;
  FDupletSet.Free;
  FWeaponSet.Free;
  FSkinSet.Free;
  inherited;
end;

procedure THero.PlaceAtCell(ACellX, ACellY: Integer);
begin
  FX := (ACellX - 1) * HeroSize; // SpriteToPixelX
  FY := ACellY * HeroSize;       // SpriteToPixelY: feet line
end;

procedure THero.DrawCrosshair(const ASprites: TSpriteRenderer;
  AFrame: Integer);
const
  FrameFiles: array [1..4] of string =
    ('target.png', 'target1.png', 'target2.png', 'target3.png');
begin
  // The art sits off-center inside its bitmap; the offsets are baked in
  // Create (measured live via the NumPad tuner, 2026-07-12). The tuner
  // stays parked on the corner cluster for the day a monitor disagrees.
  ASprites.DrawRotated(
    FWeaponCache.Get(FrameFiles[EnsureRange(AFrame, 1, 4)]),
    FMouseX + FCrossDX, FMouseY + FCrossDY, 0, False);
end;

procedure THero.ApplyWeaponPickup(AType, ACooldown, ASpeed,
  AGravity: Integer);
begin
  FWeaponType := AType;
  FFireCooldown := ACooldown;
  FBulletSpeed := ASpeed;
  FBulletGravity := AGravity;
  FTimeOfFire := 1;
end;

procedure THero.StowGun;
begin
  FStowed.Held := True;
  FStowed.WeaponType := FWeaponType;
  FStowed.FireCooldown := FFireCooldown;
  FStowed.BulletSpeed := FBulletSpeed;
  FStowed.BulletGravity := FBulletGravity;
end;

procedure THero.UnstowGun;
begin
  if not FStowed.Held then
    Exit;
  FStowed.Held := False;
  ApplyWeaponPickup(FStowed.WeaponType, FStowed.FireCooldown,
    FStowed.BulletSpeed, FStowed.BulletGravity);
end;

procedure THero.Kill;
begin
  FHeld := False;
  FDead := True;
  FDeathFrame := 9;
  FThrownTicks := 0;
  FFlingWay := 0;
  // Frozen at the moment of death: the corpse must not track the cursor
  FDeathFacingRight := FacingMouseRight;
end;

procedure THero.Revive;
begin
  FHeld := False;
  FDead := False;
  FThrownTicks := 0;
  FFlingWay := 0;
  FDropFrom := nil;
  FRidden := nil;
  FCorpseSettled := False;
  FDeathFrame := 9;
  FAction := haStand;
  FAcceleration := 0;
end;

procedure THero.SetScreenX(AX: Double);
begin
  FX := AX;
end;

function THero.WallBlocksLeft: Boolean;
var
  LeftCell, RightCell: Integer;
begin
  if FX < 2 then
    Exit(True);
  // Same probe point as the wall check inside CanIGoLeft (hero geometry:
  // leading edge FX+Bound, body row above the feet line)
  CellsOfX(Round(FX + Bound), LeftCell, RightCell);
  Result := Solid(LeftCell, CellOfY(Round(FY)) - 1);
end;

function THero.WallBlocksRight: Boolean;
var
  LeftCell, RightCell: Integer;
begin
  // Same probe point as the wall check inside CanIGoRight
  CellsOfX(Round(FX) - Bound, LeftCell, RightCell);
  Result := Solid(RightCell, CellOfY(Round(FY)) - 1);
end;

procedure THero.ShoveX(ADeltaX: Integer);
begin
  if FHeld then
    Exit;
  var StoodOnDeck := DeckUnderFeet <> nil;
  // Unit-by-unit with a probe at every position: a single pre-check
  // cannot guarantee a multi-unit displacement lands in free space
  // (bugfix queue item 12 - monster contact shoved the hero into walls)
  var StepDir := Sign(ADeltaX);
  for var i := 1 to Abs(ADeltaX) do
  begin
    if (StepDir < 0) and WallBlocksLeft then
      Break;
    if (StepDir > 0) and WallBlocksRight then
      Break;
    FX := FX + StepDir;
  end;
  if StoodOnDeck and (DeckUnderFeet = nil) then
    LoseDeck;
end;

procedure THero.RideBelt(AWay: Double);
begin
  if FHeld then
    Exit;
  if not InAir and (DeckUnderFeet <> nil) then
    Exit;
  CarryX(AWay);
end;

procedure THero.Throw(ASide: Integer);
begin
  BeginThrow(ASide, ThrowBoost, ThrowLockTicks);
end;

procedure THero.Fling(ASide: Integer; AWay: Double);
begin
  if BeginThrow(ASide, FlingBoost, FlingLockTicks) then
    FFlingWay := Sign(ASide) * AWay;
end;

procedure THero.Knock(ASide: Integer);
begin
  Knock(ASide, KnockWay);
end;

procedure THero.Knock(ASide: Integer; AWay: Double);
begin
  if FDead or FHeld or (FThrownTicks > 0) then
    Exit;
  FPending := psNone;
  // Straight down: a side fall would walk him aside on top of the knock
  FAction := haFall;
  FAcceleration := 1;
  FThrownTicks := KnockLockTicks;
  FFlingWay := Sign(ASide) * AWay;
end;

function THero.BeginThrow(ASide: Integer; ABoost: Double;
  ALockTicks: Integer): Boolean;
begin
  Result := not FDead and not FHeld and (FThrownTicks = 0);
  if not Result then
    Exit;
  FPending := psNone;
  FAction := haJump;
  if ASide > 0 then
    FAction := haJumpRight
  else if ASide < 0 then
    FAction := haJumpLeft;
  if ASide <> 0 then
    FDirection := ASide > 0;
  FAcceleration := ABoost;
  FThrownTicks := ALockTicks;
end;

// The hanging figure is the jump's: legs drawn up, as in the air
procedure THero.Hold;
begin
  if FDead then
    Exit;
  FHeld := True;
  FAction := haFall;
  FAcceleration := 0;
  FPending := psNone;
  FThrownTicks := 0;
  FFlingWay := 0;
  FDropFrom := nil;
end;

procedure THero.HoldAt(AX, AY: Double);
begin
  if not FHeld then
    Exit;
  FX := AX;
  FY := AY;
end;

procedure THero.Release;
begin
  if not FHeld then
    Exit;
  FHeld := False;
  FAcceleration := 0;
  SettleOnGround;
end;

function THero.InAir: Boolean;
begin
  Result := FAction in [haJump, haJumpLeft, haJumpRight, haFall, haFallLeft,
    haFallRight];
end;

procedure THero.NudgeMinigun(ADeltaX, ADeltaY, ADeltaLen: Integer);
begin
  FMinigunBaseX := FMinigunBaseX + ADeltaX;
  FMinigunBaseY := FMinigunBaseY + ADeltaY;
  FMinigunMuzzleLen := FMinigunMuzzleLen + ADeltaLen;
end;

procedure THero.SetY(AY: Double);
begin
  FY := AY;
  FAcceleration := 0;
  SettleOnGround;
end;

// The 2008 floor has TWO resting conventions and the teleport must
// speak both. CanIGoDown probes the row at FY-3: on screens where the
// feet rest on the TOP edge of a solid row it reports 'air' at the
// exact resting line, so a flush teleport sank ~3 units over several
// ticks and snapped back - the review 'stumble' (simulated on level2
// data: 64->67->snap 64). GroundUnderFeet probes the row just BELOW
// the feet and covers that case; CanIGoDown=False covers the other
// (feet on the BOTTOM edge of a solid row - screen 7 walls). Either
// verdict grounds the hero; only a genuinely airborne target falls
// (deviation 5 holds).
procedure THero.SettleOnGround;
begin
  // A deck holds the feet where they are: the snap to a cell line is the
  // grid's business
  if DeckUnderFeet <> nil then
  begin
    FAction := haStand;
    Exit;
  end;
  if GroundUnderFeet or not CanIGoDown then
  begin
    LandExactly;
    FAction := haStand;
  end
  else
    FAction := haFall;
end;

function THero.GroundUnderFeet: Boolean;
var
  LeftCell, RightCell: Integer;
begin
  // Same foot columns as CanIGoDown, one row lower - the row a landing
  // snap (LandExactly) would rest the feet upon
  CellsOfX(Round(FX) + Bound + 8, LeftCell, RightCell);
  if Solid(LeftCell, CellOfY(Round(FY) + 1)) then
    Exit(True);

  if CellOfX(Round(FX)) <> ScreenCols then
  begin
    CellsOfX(Round(FX) - Bound - 8, LeftCell, RightCell);
    if Solid(RightCell, CellOfY(Round(FY) + 1)) then
      Exit(True);
  end;

  Result := False;
end;

procedure THero.SetMouse(AGameX, AGameY: Integer);
begin
  FMouseX := AGameX;
  FMouseY := AGameY;
end;

// ---------------------------------------------------------------------------
// Coordinate oracles - verbatim from coordinates.pas, over the screen grid
// ---------------------------------------------------------------------------

function THero.CellOfX(APixel: Integer): Integer;
begin
  Result := Trunc(ScreenCols * APixel / ScreenWidth + 1);
end;

function THero.CellOfY(APixel: Integer): Integer;
begin
  Result := Trunc(ScreenRows * APixel / ScreenHeight + 1);
end;

procedure THero.CellsOfX(APixel: Integer; out ALeftCell, ARightCell: Integer);
begin
  ALeftCell := CellOfX(APixel);
  if APixel mod HeroSize = 0 then
    ARightCell := ALeftCell
  else
    ARightCell := ALeftCell + 1;
end;

procedure THero.CellsOfY(APixel: Integer; out ATopCell, ABottomCell: Integer);
begin
  ATopCell := CellOfY(APixel) - 1;
  if APixel mod HeroSize = 0 then
    ABottomCell := ATopCell
  else
    ABottomCell := CellOfY(APixel);
end;

function THero.Solid(ACol, ARow: Integer): Boolean;
begin
  // WhatTheSprite took 1-based cell coordinates; SolidAt is 0-based
  // and treats off-grid as air. The original did not: an unmatched
  // column ran its lookup loop to the end and read the NEXT screen's
  // cell (col 1, row 4) whatever row was asked - past the last screen,
  // bytes beyond the string. That accident walled the gravel screen
  // while level2 still had screens after it (coordinates.pas 113-131).
  Result := FLevel.SolidAt(FScreen, ACol - 1, ARow - 1);
end;

// ---------------------------------------------------------------------------
// Collision oracles - verbatim from hero.pas
// ---------------------------------------------------------------------------

function THero.CanIGoLeft: Boolean;
var
  LeftCell, RightCell: Integer;
begin
  Result := True;
  if FX < 2 then
    Result := False;

  CellsOfX(Round(FX + Bound), LeftCell, RightCell);
  if Solid(LeftCell, CellOfY(Round(FY)) - 1) then
    Result := False;

  // Edge-of-platform check: nothing under either side => start falling
  CellsOfX(Round(FX) + 2 * Bound, LeftCell, RightCell);
  var NothingAhead := not Solid(LeftCell, CellOfY(Round(FY)));
  CellsOfX(Round(FX) - 2 * Bound, LeftCell, RightCell);
  var NothingBehind := not Solid(RightCell, CellOfY(Round(FY)));
  if NothingAhead and NothingBehind and (DeckUnderFeet = nil) and Result then
  begin
    FAction := haFallLeft;
    FAcceleration := 1;
  end;

  if FY < 32 then
    Result := True;
end;

function THero.CanIGoRight: Boolean;
var
  LeftCell, RightCell: Integer;
begin
  Result := True;

  CellsOfX(Round(FX) - Bound, LeftCell, RightCell);
  if Solid(RightCell, CellOfY(Round(FY)) - 1) then
    Result := False;

  CellsOfX(Round(FX) + 2 * Bound, LeftCell, RightCell);
  var NothingAhead := not Solid(LeftCell, CellOfY(Round(FY)));
  CellsOfX(Round(FX) - 2 * Bound, LeftCell, RightCell);
  var NothingBehind := not Solid(RightCell, CellOfY(Round(FY)));
  if NothingAhead and NothingBehind and (DeckUnderFeet = nil) and Result then
  begin
    FAction := haFallRight;
    FAcceleration := 1;
  end;

  if FY < 32 then
    Result := True;
end;

function THero.CanIGoUp: Boolean;
var
  LeftCell, RightCell: Integer;
begin
  Result := True;

  CellsOfX(Round(FX) + Bound + 8, LeftCell, RightCell);
  if Solid(LeftCell, CellOfY(Round(FY) - 4) - 1) then
    Result := False;

  if CellOfX(Round(FX)) <> ScreenCols then
  begin
    CellsOfX(Round(FX) - Bound - 8, LeftCell, RightCell);
    if Solid(RightCell, CellOfY(Round(FY) - 4) - 1) then
      Result := False;
  end;

  if FY < 60 then
    Result := True;
end;

function THero.CanIGoDown: Boolean;
var
  LeftCell, RightCell: Integer;
begin
  Result := True;

  CellsOfX(Round(FX) + Bound + 8, LeftCell, RightCell);
  if Solid(LeftCell, CellOfY(Round(FY) - 3)) then
    Result := False;

  if CellOfX(Round(FX)) <> ScreenCols then
  begin
    CellsOfX(Round(FX) - Bound - 8, LeftCell, RightCell);
    if Solid(RightCell, CellOfY(Round(FY) - 3)) then
      Result := False;
  end;

  // The famous hardcode: below the screen you always fall (original kept
  // y>384 from the fixed game-unit era; with SetMaxC(512,384) it's exact).
  if (FY < 4) or (FY > ScreenHeight) then
    Result := True;
end;

function THero.CanIFlyLeft: Boolean;
var
  TopCell, BottomCell: Integer;
begin
  Result := True;
  if FX < 2 then
  begin
    Result := False;
    FX := 2;
  end;

  CellsOfY(Round(FY), TopCell, BottomCell);
  if Solid(CellOfX(Round(FX)), TopCell) then
    Result := False;
  if Solid(CellOfX(Round(FX)), BottomCell) then
    Result := False;

  if FY < 0 then
    Result := True;
end;

function THero.CanIFlyRight: Boolean;
var
  TopCell, BottomCell: Integer;
begin
  Result := True;

  CellsOfY(Round(FY), TopCell, BottomCell);
  if Solid(CellOfX(Round(FX)) + 1, TopCell) then
    Result := False;
  if Solid(CellOfX(Round(FX)) + 1, BottomCell) then
    Result := False;

  if FY < 0 then
    Result := True;
end;

// ---------------------------------------------------------------------------
// Commands - verbatim state transitions of OurHero.command
// ---------------------------------------------------------------------------

procedure THero.Command(ACmd: THeroCommand);
begin
  if FDead or FHeld or (FThrownTicks > 0) then
    Exit;

  if ACmd = hcDrop then
  begin
    DropThroughDeck;
    Exit;
  end;

  if FAction = haStand then
  begin
    if (ACmd = hcGoLeft) or (FPending = psLeft) then
    begin
      FDirection := False;
      FAction := haWalkLeft;
      FPending := psNone;
    end;
    if (ACmd = hcGoRight) or (FPending = psRight) then
    begin
      FDirection := True;
      FAction := haWalkRight;
      FPending := psNone;
    end;
    if ACmd = hcJump then
    begin
      FAction := haJump;
      BeginJumpBoost;
    end;
    Exit;
  end;

  if FAction = haJump then
  begin
    if (ACmd = hcStopJump) and (FAcceleration > Step) then
      FAcceleration := Step;
    if ((ACmd = hcGoLeft) or (FPending = psLeft)) and CanIFlyLeft then
    begin
      FDirection := False;
      FAction := haJumpLeft;
      FPending := psNone;
    end;
    if ((ACmd = hcGoRight) or (FPending = psRight)) and CanIFlyRight then
    begin
      FDirection := True;
      FAction := haJumpRight;
      FPending := psNone;
    end;
    Exit;
  end;

  if FAction = haFall then
  begin
    if ((ACmd = hcGoLeft) or (FPending = psLeft)) and CanIFlyLeft then
    begin
      FDirection := False;
      FAction := haFallLeft;
      FPending := psNone;
    end;
    if ((ACmd = hcGoRight) or (FPending = psRight)) and CanIFlyRight then
    begin
      FDirection := True;
      FAction := haFallRight;
      FPending := psNone;
    end;
    Exit;
  end;

  if FAction in [haJumpLeft, haJumpRight] then
  begin
    if (FAction = haJumpLeft) and (ACmd = hcStopLeft) then
      FAction := haJump;
    if (FAction = haJumpRight) and (ACmd = hcStopRight) then
      FAction := haJump;
    if (ACmd = hcStopJump) and (FAcceleration > Step) then
      FAcceleration := Step;
    if (ACmd = hcGoLeft) and CanIFlyLeft then
    begin
      FDirection := False;
      FAction := haJumpLeft;
    end;
    if (ACmd = hcGoRight) and CanIFlyRight then
    begin
      FDirection := True;
      FAction := haJumpRight;
    end;
    Exit;
  end;

  if FAction in [haFallLeft, haFallRight] then
  begin
    if (FAction = haFallLeft) and (ACmd = hcStopLeft) then
      FAction := haFall;
    if (FAction = haFallRight) and (ACmd = hcStopRight) then
      FAction := haFall;
    if (ACmd = hcGoLeft) and CanIFlyLeft then
    begin
      FDirection := False;
      FAction := haFallLeft;
    end;
    if (ACmd = hcGoRight) and CanIFlyRight then
    begin
      FDirection := True;
      FAction := haFallRight;
    end;
    Exit;
  end;

  if FAction in [haWalkLeft, haWalkRight] then
  begin
    if ACmd = hcJump then
    begin
      if FAction = haWalkLeft then
        FAction := haJumpLeft
      else
        FAction := haJumpRight;
      BeginJumpBoost;
      Exit;
    end;
    if (FAction = haWalkLeft) and (ACmd = hcStopLeft) then
      FAction := haStand;
    if (FAction = haWalkRight) and (ACmd = hcStopRight) then
      FAction := haStand;
    if ACmd = hcGoLeft then
    begin
      FDirection := False;
      FAction := haWalkLeft;
    end;
    if ACmd = hcGoRight then
    begin
      FDirection := True;
      FAction := haWalkRight;
    end;
  end;
end;

// ---------------------------------------------------------------------------
// Tick - verbatim OurHero.Timer (33 Hz, the real 2008 rate)
// ---------------------------------------------------------------------------

// Promoted from a Tick-nested subprogram once SetY became the second
// caller: it never captured Tick's locals anyway.
procedure THero.LandExactly;
var
  TopCell, BottomCell: Integer;
begin
  // "So the hero lands EXACTLY on the ground, not somewhere above :)))"
  FY := FY + 16;
  CellsOfY(Round(FY), TopCell, BottomCell);
  FY := TopCell * HeroSize; // SpriteToPixelY(cell)
end;

function THero.FacingMouseRight: Boolean;
begin
  Result := FMouseX > FX + HeroSize div 2;
end;

procedure THero.AdvanceWalkFrame;
begin
  FCurrentSprite := FCurrentSprite + WalkFrameAdvance;
  if FCurrentSprite > 8.1 then // 'CurrentSprite > 8.1' verbatim
    FCurrentSprite := 1;
end;

procedure THero.FallOneTick;
begin
  FallStep(FY, FAcceleration);
end;

procedure THero.RiseOneTick(ANextFall: THeroAction);
begin
  if not RiseStep(FY, FAcceleration) then
    FAction := ANextFall;
end;

procedure THero.BumpCeiling(ANextFall: THeroAction);
begin
  FAction := ANextFall;
  FAcceleration := FAcceleration / CeilingBumpDivisor;
end;

procedure THero.BeginJumpBoost;
begin
  FAcceleration := Step * StartUscor;
  case FForm of
    hfIce:
      FAcceleration := FAcceleration * IceJumpBoost;
    hfMoon:
      FAcceleration := FAcceleration * MoonJumpBoost;
  end;
end;

// The landing of a straight fall, after the feet are set: a side held
// in the air takes over at once
procedure THero.StandAfterFall;
begin
  FAction := haStand;
  if FPending = psLeft then
    FAction := haWalkLeft;
  if FPending = psRight then
    FAction := haWalkRight;
  FPending := psNone;
end;

// ---------------------------------------------------------------------------
// Pads - the hero stands on a deck by his middle, as on the grid
// ---------------------------------------------------------------------------

function THero.DeckUnderFeet: TPad;
begin
  if FHeld then
    Exit(nil);
  var Middle := FX + HeroSize / 2;
  Result := FPads.DeckUnder(FScreen, Middle, Middle, FY);
end;

// After the tick: a deck the feet came down onto, or one that rose into
// them, holds them there and is told so - a pad that plunges starts to
// give way; a falling body sinks it a little. A rising jump lands
// nowhere. The deck dropped through is let by, and forgotten once the
// feet are under it.
function THero.LandOnDeck(APrevY: Double): Boolean;
begin
  if FAction in [haJump, haJumpLeft, haJumpRight] then
    Exit(False);
  var Middle := FX + HeroSize / 2;
  var Deck := FPads.DeckCrossed(FScreen, Middle, Middle, APrevY, FY,
    FDropFrom);
  // Under the body, not just the deck: a deck going down would catch up
  if (FDropFrom <> nil) and (FY > FDropFrom.Top + HeroSize) then
    FDropFrom := nil;
  if Deck = nil then
    Exit(False);
  if FAction in [haFall, haFallLeft, haFallRight] then
    Deck.Press(FAcceleration);
  Deck.Tread;
  FY := Deck.Top;
  FAcceleration := 0;
  Result := True;
end;

// Before the tick: the deck the feet stood on a tick ago takes them where
// it went - across while no wall stands in the way, up while the head is
// clear. A deck that would crush the hero into the ceiling rises through
// him instead, and he falls; one going down through the grid leaves him
// standing on it and goes on alone; one a wall has pulled from under him leaves
// him to the ground below, standing or walking - a walk into that wall
// sees no ledge, the way is shut - and the corpse too. So does a shelf
// that has slid into its wall. A heeled deck slides him down it.
procedure THero.RideDeck;
begin
  var Middle := FX + HeroSize / 2;
  var Deck := FPads.DeckCarrying(FScreen, Middle, Middle, FY);
  if Deck = nil then
  begin
    // Withdrawn is seen in the pads' own tick; a deck taken away outside
    // it - put to sleep after his tick, or left on another screen - is
    // seen only by having stood on one
    var Lost := (FRidden <> nil) or FPads.DeckWithdrawn(FScreen, Middle,
      Middle, FY);
    if Lost then
      LoseDeck;
    Exit;
  end;

  CarryX(Deck.MotionX + Deck.RiderSlide);

  var Rising := Deck.Top < FY;
  if Rising and not CanIGoUp then
  begin
    FDropFrom := Deck;
    FAction := haFall;
    FAcceleration := 1;
    Exit;
  end;
  if not SinkTo(Deck.Top) then
  begin
    FDropFrom := Deck;
    LandExactly;
    Exit;
  end;
  FY := Deck.Top;

  if DeckUnderFeet <> nil then
    Exit;
  FCorpseSettled := False;
  if FAction = haStand then
    SettleOnGround
  else
    LoseDeck;
end;

// Down with the deck a unit at a time, the floor asked before every one,
// as ShoveX asks the wall: False when the grid holds the feet above
// ADeckTop. A deck level with them or above them takes nothing from here.
function THero.SinkTo(ADeckTop: Double): Boolean;
begin
  while FY < ADeckTop do
  begin
    if GroundUnderFeet then
      Exit(False);
    if ADeckTop - FY > 1 then
      FY := FY + 1
    else
      FY := ADeckTop;
  end;
  Result := True;
end;

// The deck is underfoot no more: it slid into its wall, or the hero was
// shoved off its edge. A foot on the grid's floor still holds him; else
// he falls the way he was going, as off a ledge - a stand asks the floor
// nothing, and a walk only sees the ledge once the cells on both sides
// of him are empty.
procedure THero.LoseDeck;
begin
  FCorpseSettled := False;
  if GroundUnderFeet or not CanIGoDown then
    Exit;
  case FAction of
    haStand:
      FAction := haFall;
    haWalkLeft:
      FAction := haFallLeft;
    haWalkRight:
      FAction := haFallRight;
  else
    Exit;
  end;
  FAcceleration := 1;
end;

procedure THero.LookDown;
begin
  if FDead or (DeckUnderFeet <> nil) then
    Exit;
  LoseDeck;
end;

// A unit at a time, the wall asked before every one, as ShoveX: a knocked
// deck goes several units a tick, more than one look ahead vouches for
procedure THero.CarryX(AWay: Double);
begin
  var Rest := AWay;
  while Rest <> 0 do
  begin
    var Step := EnsureRange(Rest, -1.0, 1.0);
    if (Step < 0) and WallBlocksLeft then
      Exit;
    if (Step > 0) and WallBlocksRight then
      Exit;
    // Never past the line the left door puts him back on after the tick:
    // a deck is judged under the feet he keeps, or one carried off from
    // under them is never seen to go
    FX := FX + Step;
    if FX < LeftDoorStop then
      FX := LeftDoorStop;
    Rest := Rest - Step;
  end;
end;

function THero.DeckLift(AAlpha: Single): Single;
begin
  var Deck := DeckUnderFeet;
  if Deck = nil then
    Exit(0);
  Result := Deck.Lift(AAlpha) + Deck.HeelLift(FX + HeroSize / 2, AAlpha);
end;

function THero.DeckSlide(AAlpha: Single): Single;
begin
  var Deck := DeckUnderFeet;
  if Deck = nil then
    Exit(0);
  Result := FX - Round(FX) + Deck.Glide(AAlpha).X;
end;

// Down through the deck underfoot - from a stand or a walk, the way a
// ledge is walked off. The grid's floor lets nobody through.
procedure THero.DropThroughDeck;
begin
  if not (FAction in [haStand, haWalkLeft, haWalkRight]) then
    Exit;
  var Deck := DeckUnderFeet;
  if Deck = nil then
    Exit;
  FDropFrom := Deck;
  case FAction of
    haWalkLeft:
      FAction := haFallLeft;
    haWalkRight:
      FAction := haFallRight;
  else
    FAction := haFall;
  end;
  FAcceleration := 1;
end;

procedure THero.TickGun;
begin
  SetWeaponAngle;
  if FTimeOfFire < FFireCooldown then // TWeapon.Timer
    Inc(FTimeOfFire);
end;

procedure THero.Tick;
begin
  TickMotion;
  FRidden := DeckUnderFeet;
end;

procedure THero.TickMotion;
var
  PrevY: Double; // the feet where the last tick left them
begin
  if FHeld then
  begin
    TickGun;
    Exit;
  end;
  PrevY := FY;
  RideDeck;
  // On the ground the drop is over, whatever stopped it
  if FAction in [haStand, haWalkLeft, haWalkRight] then
    FDropFrom := nil;
  TickGun;
  if FThrownTicks > 0 then
    Dec(FThrownTicks);

  if FDead then
  begin
    if FDeathFrame < 16 then
      FDeathFrame := FDeathFrame + DeathFrameAdvance;
    // Improvement over 2008 (where a corpse froze mid-air): the body
    // obeys gravity and comes to rest on the ground.
    // One-shot landing: the live hero's CanIGoDown probes upward and
    // reports 'fall' again from the very cell line a body rests on -
    // checking it every tick made the corpse bounce. Settle once, done.
    if not FCorpseSettled then
    begin
      if DeckUnderFeet <> nil then
        FCorpseSettled := True
      else if CanIGoDown then
      begin
        FallOneTick;
        FCorpseSettled := LandOnDeck(PrevY);
      end
      else
      begin
        FY := (Trunc(FY) div HeroSize) * HeroSize;
        FAcceleration := 0;
        FCorpseSettled := True;
      end;
    end;
    Exit;
  end;

  case FAction of
    haWalkRight:
      begin
        AdvanceWalkFrame;
        if CanIGoRight then
          FX := FX + Step;
      end;

    haWalkLeft:
      begin
        AdvanceWalkFrame;
        if CanIGoLeft then
          FX := FX - Step;
      end;

    haFall:
      if CanIGoDown then
        FallOneTick
      else
      begin
        LandExactly;
        StandAfterFall;
      end;

    haFallLeft:
      if CanIGoDown then
      begin
        if CanIFlyLeft then
        begin
          FX := FX - Step;
          FallOneTick;
        end
        else
        begin
          FAction := haFall;
          FPending := psLeft;
        end;
      end
      else
      begin
        LandExactly;
        FAction := haWalkLeft;
      end;

    haFallRight:
      if CanIGoDown then
      begin
        if CanIFlyRight then
        begin
          FX := FX + Step;
          FallOneTick;
        end
        else
        begin
          FAction := haFall;
          FPending := psRight;
        end;
      end
      else
      begin
        LandExactly;
        FAction := haWalkRight;
      end;

    haJump:
      if CanIGoUp then
        RiseOneTick(haFall)
      else
        BumpCeiling(haFall);

    haJumpRight:
      if not CanIFlyRight then
      begin
        FAction := haJump;
        FPending := psRight;
      end
      else if CanIGoUp then
      begin
        FX := FX + Step;
        RiseOneTick(haFallRight);
      end
      else
        BumpCeiling(haFallRight);

    haJumpLeft:
      if not CanIFlyLeft then
      begin
        FAction := haJump;
        FPending := psLeft;
      end
      else if CanIGoUp then
      begin
        FX := FX - Step;
        RiseOneTick(haFallLeft);
      end
      else
        BumpCeiling(haFallLeft);
  end;

  // A fall that came down onto a deck lands there, as on the grid's floor
  if LandOnDeck(PrevY) then
    case FAction of
      haFall:
        StandAfterFall;
      haFallLeft:
        FAction := haWalkLeft;
      haFallRight:
        FAction := haWalkRight;
    end;

  if FFlingWay = 0 then
    Exit;
  if InAir then
    CarryX(FFlingWay)
  else
    FFlingWay := 0;
end;

// ---------------------------------------------------------------------------
// Fire - verbatim TWeapon.Fire (spawn point x+16, y+8; left adds 180)
// ---------------------------------------------------------------------------

function THero.Fire: Boolean;
const
  Spread = 5; // 'rasbros'
  MinigunNarrowAngle = 5;
  MinigunWideAngle = 10;
var
  BaseAngle: Integer;
  SpawnX, SpawnY: Double;
begin
  if FDead or FHeld then
    Exit(False);
  if FTimeOfFire <> FFireCooldown then
    Exit(False);

  SpawnX := Round(FX) + HeroSize div 2;
  SpawnY := Round(FY) + HeroSize div 4;
  BaseAngle := Round(FWeaponAngle);
  if not FDirection then
    BaseAngle := BaseAngle + 180;
  if FLook.MuzzleReach > 0 then
  begin
    var Along := BaseAngle * Pi / 180;
    SpawnX := SpawnX + FLook.MuzzleReach * Cos(Along);
    SpawnY := SpawnY - FLook.MuzzleReach * Sin(Along);
  end;

  case FWeaponType of
    0: // pistol
      FBullets.NewBullet(FBulletSpeed, SpawnX, SpawnY, BaseAngle,
        FBulletGravity, True);

    1: // shotgun: five pellets with positional spread
      for var i := 1 to 5 do
        FBullets.NewBullet(FBulletSpeed,
          SpawnX + Random(Spread) - Spread,
          SpawnY + Random(Spread) - Spread,
          BaseAngle, FBulletGravity, True);

    2: // grenade launcher: a 22-pellet cloud
      for var i := 1 to 22 do
        FBullets.NewBullet(FBulletSpeed,
          SpawnX + Round(Random(Spread * 2) - Spread * 2),
          SpawnY + Round(Random(Spread) * 1.5 - Spread * 1.5),
          BaseAngle, FBulletGravity, True);

    3: // chain: three bullets offset by a unit each
      for var i := 0 to 2 do
        FBullets.NewBullet(FBulletSpeed, SpawnX + i, SpawnY,
          BaseAngle, FBulletGravity, True);

    4: // minigun: a doubled center line and a side pair alternating
       // narrow/wide, all born at the muzzle (see the const block above)
      begin
        var Rad := BaseAngle * Pi / 180;
        var MuzzleX := Round(FX) + FMinigunBaseX +
          FMinigunMuzzleLen * Cos(Rad);
        var MuzzleY := Round(FY) + FMinigunBaseY -
          FMinigunMuzzleLen * Sin(Rad);
        FBullets.NewBullet(FBulletSpeed, MuzzleX, MuzzleY, BaseAngle,
          FBulletGravity, True);
        // Half a flight step behind, so the two never overlap on screen
        var Trail := FBulletSpeed div 2;
        FBullets.NewBullet(FBulletSpeed, MuzzleX - Trail * Cos(Rad),
          MuzzleY + Trail * Sin(Rad), BaseAngle, FBulletGravity, True);
        var SideAngle := IfThen(FMinigunUpDown, MinigunNarrowAngle,
          MinigunWideAngle);
        FBullets.NewBullet(FBulletSpeed, MuzzleX, MuzzleY,
          BaseAngle + SideAngle, FBulletGravity, True);
        FBullets.NewBullet(FBulletSpeed, MuzzleX, MuzzleY,
          BaseAngle - SideAngle, FBulletGravity, True);
        FMinigunUpDown := not FMinigunUpDown;
      end;

    DupletWeapon:
      begin
        var Spawn: TSdlFPoint;
        Spawn.X := SpawnX;
        Spawn.Y := SpawnY;
        FireDuplet(Spawn, BaseAngle);
      end;

    OrbLauncherWeapon:
      begin
        var Spawn: TSdlFPoint;
        Spawn.X := SpawnX;
        Spawn.Y := SpawnY;
        FireOrb(Spawn, BaseAngle);
      end;
  end;

  FTimeOfFire := 0;
  Result := True;
end;

// Two barrels, a cloud of red shot out of each, born at the muzzle. ASpawn - where the 2008 guns fire from, at
// the hand.
procedure THero.FireDuplet(const ASpawn: TSdlFPoint; ABaseAngle: Integer);
const
  // From the hand to the muzzle along the shot, and the bores above it:
  // the held frame's middle is 10 ahead of the arm, the muzzle 23.5 ahead
  // of the middle and 4 above it
  MuzzleReach = 32;
  BoreLift = 2;
  // Half the distance between the two bores, across the shot
  BoreHalfGap = 1;
  PelletsPerBarrel = 6;
  // The shot of a barrel leaves from a square this many units across
  PelletSpread = 6;
begin
  var Rad := ABaseAngle * Pi / 180;
  var AlongX := Cos(Rad);
  var AlongY := -Sin(Rad);
  // The gun is mirrored when it points left: its top stays up
  var Upright := IfThen(AlongX >= 0, 1, -1);
  for var Barrel := 0 to 1 do
  begin
    var Across := BoreLift * Upright + IfThen(Barrel = 0, -BoreHalfGap,
      BoreHalfGap);
    var BoreX := ASpawn.X + MuzzleReach * AlongX + Across * AlongY;
    var BoreY := ASpawn.Y + MuzzleReach * AlongY - Across * AlongX;
    for var i := 1 to PelletsPerBarrel do
      FBullets.NewBullet(FBulletSpeed,
        BoreX + Random * PelletSpread - PelletSpread / 2,
        BoreY + Random * PelletSpread - PelletSpread / 2,
        ABaseAngle, FBulletGravity, True, blRed);
  end;
end;

// ---------------------------------------------------------------------------
// Weapon angle - verbatim SetWeaponAngle
// ---------------------------------------------------------------------------

procedure THero.SetWeaponAngle;
var
  DeltaX, DeltaY, Distance: Double;
begin
  DeltaX := FMouseX - FX - 16;
  DeltaY := FMouseY - FY + 16;
  Distance := Round(Sqrt(DeltaY * DeltaY + DeltaX * DeltaX));
  if Distance = 0 then
    Exit;

  // 2008 had whole coordinates, so |DeltaY| <= Distance held by itself.
  // A deck between the rows leaves the feet on a fraction: a rounded-down
  // Distance pushes the ratio past 1 and ArcSin answers NaN. On whole
  // coordinates the clamp is a no-op, so the gun aims exactly as before.
  var Sine := EnsureRange(DeltaY / Distance, -1.0, 1.0);
  // Verbatim: the sign flips follow the WALK direction, not the cursor.
  FWeaponAngle := -Round(57.296 * ArcSin(Sine));
  if not FDirection then
    FWeaponAngle := -FWeaponAngle;
  if FDirection and (DeltaX < 0) then
    FWeaponAngle := -(FWeaponAngle + 180);
  if (not FDirection) and (DeltaX > 0) then
    FWeaponAngle := -(FWeaponAngle + 180);
end;

// ---------------------------------------------------------------------------
// Drawing - verbatim OurHero.Put frame selection
// ---------------------------------------------------------------------------

function THero.Pose: THeroPose;
var
  Frame: Integer;
  FacingRight: Boolean;
begin
  Result.Left := Round(FX);
  Result.Top := Round(FY - HeroSize + FSink);

  if FDead then
  begin
    Result.Frame := Min(Round(FDeathFrame), 16);
    Result.Texture := FrameTexture(Result.Frame);
    Result.Mirrored := not FDeathFacingRight;
    Exit;
  end;

  FacingRight := FacingMouseRight;
  case FAction of
    haStand:
      Frame := 1;
    haWalkLeft:
      // Walking away from the cursor plays the cycle backwards
      if FacingRight then
        Frame := 9 - RoundHalfUp(FCurrentSprite)
      else
        Frame := RoundHalfUp(FCurrentSprite);
    haWalkRight:
      if FacingRight then
        Frame := RoundHalfUp(FCurrentSprite)
      else
        Frame := 9 - RoundHalfUp(FCurrentSprite);
    haJump, haFall:
      Frame := 2;
  else
    Frame := 6; // directional jumps and falls
  end;

  Frame := EnsureRange(Frame, 1, 8);
  if FForm in SuitForms then
    Frame := Frame + 16; // the ice skin lives at frames 17..24

  Result.Frame := Frame;
  Result.Texture := FrameTexture(Frame);
  Result.Mirrored := not FacingRight;
end;

// One black orb out of the muzzle. ASpawn - where the 2008 guns fire from,
// at the hand.
procedure THero.FireOrb(const ASpawn: TSdlFPoint; ABaseAngle: Integer);
const
  // From the hand to the muzzle along the shot: the held frame's middle is
  // 10 ahead of the arm, the muzzle 13.75 ahead of the middle, on the
  // bore's line within a unit and a half
  MuzzleReach = 22;
begin
  var Rad := ABaseAngle * Pi / 180;
  FBullets.NewBullet(FBulletSpeed, ASpawn.X + MuzzleReach * Cos(Rad),
    ASpawn.Y - MuzzleReach * Sin(Rad), ABaseAngle, FBulletGravity, True, blOrb);
end;

procedure THero.Draw(const ASprites: TSpriteRenderer);
begin
  var Shown := Pose;
  ASprites.Draw(Shown.Texture, Shown.Left, Shown.Top, Shown.Mirrored);
  DrawArm(ASprites);
end;

procedure THero.DrawArm(const ASprites: TSpriteRenderer);
begin
  if not FDead then
    DrawWeapon(ASprites, FacingMouseRight);
end;

// Verbatim geometry of weapon.pas TWeapon.Put, collapsed from its four
// copy-pasted branches (walk direction x mouse side) into the three
// orthogonal switches they actually encoded:
//   - flip, anchor X (18/22) and the one-pixel gun lift (-16/-15)
//     follow the MOUSE side;
//   - the barrel trig angle follows the WALK direction (+180 when
//     walking left);
//   - the sprite draw angle takes +180 exactly when walk and mouse
//     DISAGREE - the moonwalk pose.
// Every constant is the original's, quirks included; the four cases
// were replayed against the old branches before the collapse.
procedure THero.DrawWeapon(const ASprites: TSpriteRenderer;
  AMouseRight: Boolean);
const
  AnchorMouseRight = 18; // arm pivot X offsets, weapon.pas verbatim
  AnchorMouseLeft = 22;
  BarrelReachX = 10;     // gun offset trig radii
  BarrelReachY = 8;
var
  ArmFrame: Integer;
  AnchorX, GunOffsetY: Integer;
  DrawAngle, BarrelRad: Double;
begin
  if FForm = hfNormal then
    ArmFrame := 2
  else
    ArmFrame := 1;

  if AMouseRight then
  begin
    AnchorX := AnchorMouseRight;
    GunOffsetY := -16; // the odd one-pixel lift lives on this side only
  end
  else
  begin
    AnchorX := AnchorMouseLeft;
    GunOffsetY := -15;
  end;

  DrawAngle := FWeaponAngle;
  if FDirection <> AMouseRight then
    DrawAngle := FWeaponAngle + 180;

  if FDirection then
    BarrelRad := FWeaponAngle * Pi / 180
  else
    BarrelRad := (FWeaponAngle + 180) * Pi / 180;

  var ArmX := Round(FX) + ShiftX + AnchorX;
  var ArmY := Round(FY) + Shift - 15;
  if FLook.Custom then
  begin
    ArmX := Round(FX) + FLook.ShoulderX;
    if not AMouseRight then
      ArmX := Round(FX) + HeroSize - FLook.ShoulderX;
    ArmY := Round(FY) - HeroSize + FSink + FLook.ShoulderY;
  end;
  var Flip := not AMouseRight;
  ASprites.DrawRotated(FWeaponFrames[ArmFrame], ArmX, ArmY,
    AngleSign * DrawAngle, Flip);
  var GunX := ArmX + Round(BarrelReachX * Cos(BarrelRad));
  var GunY := Round(FY) + Shift + GunOffsetY - Round(BarrelReachY * Sin(BarrelRad));
  case FWeaponType of
    DupletWeapon:
      ASprites.DrawRotated(FDupletHeld, GunX, GunY, AngleSign * DrawAngle, Flip,
        DupletHeldSide);
    OrbLauncherWeapon:
      ASprites.DrawRotated(FOrbLauncherHeld, GunX, GunY, AngleSign * DrawAngle, Flip,
        OrbLauncherHeldSide);
  else
    ASprites.DrawRotated(FWeaponFrames[FWeaponType + 3], GunX, GunY,
      AngleSign * DrawAngle, Flip);
  end;
end;

end.
