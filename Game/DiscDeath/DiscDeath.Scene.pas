{
  DiscDeath.Scene - the death of TEK-R1 as it goes: its clock, how the
  rings stand at any moment, how hard the vortex pulls and where the eye
  is. The last line of the protocol: the rim runs the other way till its
  segments are gone, the rings part and lock into one plane, the field
  falls in on itself, the dark, the blow; the eye outlives them all,
  drops, rolls to the hero's feet, looks at him and goes out.

  The moments and the numbers are the stand's (tools/disc-death), so a
  second named here is a second there. The first of them, up to the last
  shot, are the fight's: the scene begins at LastShotAt.

  It draws nothing (DiscDeath.Painter) and bends nothing: the game starts
  the upheaval (Game.Upheaval) when BendDue is told, and the two clocks go
  tick for tick from there. The eye is a body of its own: it falls to
  whatever is solid under it, hops, rides it if it moves, and rolls off an
  edge; over a pit
  there is nothing to catch it.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Scene;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core, Effects.Sparks, Effects.Footing,
  Game.Upheaval, DiscDeath.Space;

const
  // The scene's moments, seconds
  LastShotAt = 0.62;
  StillAt = 1.5; // the rim has run down
  WakeAt = 2.0; // the eye lights, the rim goes the other way
  VortexAt = 2.9;
  BendAt = 3.0;
  LockAt = 4.75; // the rings in one plane
  FallAt = 5.15;
  DarkAt = 5.42;
  BurstAt = 5.86;
  // The frame of the blow stays this long
  BlowFrameSeconds = 0.045;

  // The plane the rings lock in: near edge on, the poles all but upright
  LockedPose: TRingPose = (Tilt: 1.33; Head: -0.16);

type
  // The disc at one moment
  TDiscState = record
    Now: Double;
    X, Y: Double; // trembling
    Spin, Rate: Double; // of the rim, radians, and a second
    Charge: Double; // 0..1, how much it has drawn in
    Gyro: Double; // 0..1, how far the rings are parted
    Lock: Double; // 0..1
    Fall: Double; // 0..1
    Size: Double; // share of its own
    Smear: Double; // 0..1, the segments run together
    Heat: Double; // 0..1
    Outer, Inner: TRingPose;
    Field: Double; // reach of the field, units
  end;

  // The eye after the blow
  TEyeState = record
    Shown: Boolean;
    X, Y: Double;
    Turn: Double; // radians
    Awake: Double; // 0..1, how open it is to the hero
    Glow: Double; // 0..1
    LookX, LookY: Double; // where it looks, a unit long at most
  end;

  TDiscScene = class
  private const
    ColumnWidth = 8;
    ColumnCount = 64;
  private
    FSolid: TSolidProbe;
    FFooting: TFooting;
    FRunning: Boolean;
    FTicks: Integer;
    FHeart: TSdlFPoint;
    FHero: TSdlFPoint;
    FSpinAtShot: Double;
    FRateAtShot: Double;
    FWay: Double; // which way the rim runs away, 1 or -1
    FBendDue: Boolean;
    FBlew: Boolean;
    FGround: array [0..ColumnCount - 1] of Double;
    FEyeX, FEyeY, FEyeTurn: Double;
    FLastEyeX, FLastEyeY, FLastEyeTurn: Double;
    FEyeSpeedX, FEyeSpeedY: Double; // units a second
    FEyeLands: Boolean;
    FEyeOpens: Boolean;
    FEyeRests: Boolean;
    FEyeLooksAt: Double; // the second it opens on the hero
    function RunDown(ANow: Double): Double;
    function RunAway(ANow: Double): Double;
    function RateAt(ANow: Double): Double;
    function SpinAt(ANow: Double): Double;
    procedure MeasureGround;
    procedure DropEye;
    procedure TickEye;
    procedure RideDeck;
    procedure MoveEye(ASeconds: Double);
    procedure LandEye;
    function EyeStands: Boolean;
    function EyeGlow(ANow: Double): Double;
  public
    // ASolid, AFooting - of the hero's screen, in screen units
    constructor Create(const ASolid: TSolidProbe; const AFooting: TFooting);
    // ASpin, ARate - the turn of the rim at the last shot, radians
    // clockwise and radians a tick
    procedure Start(const AHeart: TSdlFPoint; ASpin, ARate: Double);
    procedure Clear;
    // Once per logic tick, after the pads have moved; AHero - his middle
    procedure Tick(const AHero: TSdlFPoint);
    function Seconds(AAlpha: Single): Double;
    function StateAt(AAlpha: Single): TDiscState;
    function EyeAt(AAlpha: Single): TEyeState;
    // The stages of the upheaval left from this tick on
    function PlanLeft: TUpheavalPlan;
    // Takes a bullet along: turns its way, units a tick, into the vortex.
    // True - the vortex has it, and there is no bullet any more
    function Swallows(AX, AY: Double; var ADX, ADY: Double): Boolean;
    // The first solid below the heart in the column of AX as it was at the
    // blow; False - a pit
    function TryGroundAt(AX: Double; out AY: Double): Boolean;
    // How strongly the light of the disc and of the blast falls on the
    // world: past 1 it is lit twice
    function LightAt(AAlpha: Single): Double;
    property Running: Boolean read FRunning;
    property Heart: TSdlFPoint read FHeart;
    property Hero: TSdlFPoint read FHero;
    // Dead iron: a bullet rings off it
    function Lifeless: Boolean;
    // The vortex takes bullets
    function Pulls: Boolean;
    // What else is on the screen stands still
    function HoldsWorld: Boolean;
    // Nothing wounds the hero
    function Spares: Boolean;
    // On this tick only
    property BendDue: Boolean read FBendDue;
    property Blew: Boolean read FBlew;
    property EyeLands: Boolean read FEyeLands;
    property EyeOpens: Boolean read FEyeOpens;
  end;

implementation

uses
  System.Math, Game.Space;

const
  SceneTicksPerSecond = 33; // tickRate of Game.Config

  // The rim running away: at once, at its fastest, radians a second, how
  // long it takes and how late most of it comes
  AwayStart = 0.8;
  AwayMost = 72;
  AwaySeconds = 1.7;
  AwayPower = 2.6;
  // The segments begin to run together at this share of BlurRate
  BlurRate = 33;
  BlurFrom = 0.1;
  BlurSpan = 0.75;

  // The dead disc sags, and the protocol lifts it back
  Sag = 7;
  RiseDone = 3.0;
  FieldReach = 84;

  // The vortex takes a bullet from here in, units, and from here it has it
  PullReach = 260;
  SwallowRadius = 13;
  PullGrip = 0.5; // the most of its way turned in a tick
  SlowestCaught = 7; // units a tick
  // Inward and round: the share of round far off and at the heart
  WindFar = 0.75;
  WindNear = 0.25;

  WorldWakesAfter = 0.35; // seconds after the blow
  SparedAfter = 2.0;

  // The eye: when it drops out of the fire, how it falls, units a second
  // squared, and what a hop leaves of its speed
  EyeDropsAfter = 0.22;
  EyeGravity = 620;
  EyeToss = 60;
  HopKeep = 0.42;
  HopGrip = 0.75;
  LeastHop = 45; // slower than this it hops no more
  RollDrag = 70; // units a second squared
  StillSpeed = 3;
  EyeFastest = 95.0;
  EyeSlowest = 40.0;
  // It heads for his feet and stops short of him, units
  EyeHaste = 0.75; // of the way a second
  ShortOfHero = 26;
  HopHaste = 1.6; // of the way left a second, at most
  EyeSteps = 6; // of a tick
  // It takes its time before it looks, and looks so long
  EarliestLook = 2.79; // after the blow
  LookAfterRest = 0.45;
  LookSeconds = 0.95;
  LookOpens = 0.12;
  DyingLook = 0.55; // the light fails for the last of the look

constructor TDiscScene.Create(const ASolid: TSolidProbe;
  const AFooting: TFooting);
begin
  inherited Create;
  FSolid := ASolid;
  FFooting := AFooting;
end;

procedure TDiscScene.Start(const AHeart: TSdlFPoint; ASpin, ARate: Double);
begin
  FRunning := True;
  FTicks := 0;
  FHeart := AHeart;
  FHero := AHeart;
  FSpinAtShot := ASpin;
  FRateAtShot := ARate * SceneTicksPerSecond;
  FWay := 1;
  if ARate > 0 then
    FWay := -1;
  FBendDue := False;
  FBlew := False;
  FEyeLands := False;
  FEyeOpens := False;
  FEyeRests := False;
  FEyeLooksAt := MaxDouble;
end;

procedure TDiscScene.Clear;
begin
  FRunning := False;
  FBendDue := False;
  FBlew := False;
  FEyeLands := False;
  FEyeOpens := False;
end;

function TDiscScene.Seconds(AAlpha: Single): Double;
begin
  Result := LastShotAt + (FTicks + AAlpha) / SceneTicksPerSecond;
end;

procedure TDiscScene.Tick(const AHero: TSdlFPoint);
begin
  if not FRunning then
    Exit;
  var Before: Double := Seconds(0);
  Inc(FTicks);
  var Now: Double := Seconds(0);
  FHero := AHero;
  FBendDue := (Before < BendAt) and (Now >= BendAt);
  FBlew := (Before < BurstAt) and (Now >= BurstAt);
  if FBlew then
  begin
    MeasureGround;
    DropEye;
  end;
  FEyeLands := False;
  if Now >= BurstAt + EyeDropsAfter then
    TickEye;
  FEyeOpens := (Before < FEyeLooksAt) and (Now >= FEyeLooksAt);
end;

function TDiscScene.PlanLeft: TUpheavalPlan;
begin
  Result.Gather := LockAt - Seconds(0);
  Result.Hold := FallAt - LockAt;
  Result.Fall := DarkAt - FallAt;
  Result.Dark := BurstAt - DarkAt;
end;

function TDiscScene.Lifeless: Boolean;
begin
  Result := FRunning and (Seconds(0) < WakeAt);
end;

function TDiscScene.Pulls: Boolean;
begin
  Result := FRunning and (Seconds(0) >= WakeAt) and (Seconds(0) < DarkAt);
end;

function TDiscScene.HoldsWorld: Boolean;
begin
  Result := FRunning and (Seconds(0) < BurstAt + WorldWakesAfter);
end;

function TDiscScene.Spares: Boolean;
begin
  Result := FRunning and (Seconds(0) < BurstAt + SparedAfter);
end;

// ---------------------------------------------------------------------------
// The rim. Its turn is the sum of its rate, taken in closed form: the frame
// between two ticks asks for it anywhere
// ---------------------------------------------------------------------------

function TDiscScene.RateAt(ANow: Double): Double;
begin
  if ANow < WakeAt then
    Exit(FRateAtShot * Sqr(1 - Risen(ANow, LastShotAt, StillAt)));
  Result := FWay * (AwayStart +
    AwayMost * Power(Bounded((ANow - WakeAt) / AwaySeconds), AwayPower));
end;

// The integral of the square of 1 - smoothstep, in shares of the way
function TDiscScene.RunDown(ANow: Double): Double;
begin
  var Way: Double := StillAt - LastShotAt;
  var Share: Double := Bounded((ANow - LastShotAt) / Way);
  Result := FRateAtShot * Way * (Share - 2 * Power(Share, 3) + Power(Share, 4) +
    9 / 5 * Power(Share, 5) - 2 * Power(Share, 6) + 4 / 7 * Power(Share, 7));
end;

function TDiscScene.RunAway(ANow: Double): Double;
begin
  var Since: Double := ANow - WakeAt;
  if Since <= 0 then
    Exit(0);
  var Share: Double := Bounded(Since / AwaySeconds);
  var Gathered: Double := AwayMost * AwaySeconds / (AwayPower + 1) *
    Power(Share, AwayPower + 1);
  if Since > AwaySeconds then
    Gathered := Gathered + AwayMost * (Since - AwaySeconds);
  Result := FWay * (AwayStart * Since + Gathered);
end;

function TDiscScene.SpinAt(ANow: Double): Double;
begin
  Result := FSpinAtShot + RunDown(ANow) + RunAway(ANow);
end;

function TDiscScene.StateAt(AAlpha: Single): TDiscState;
begin
  var Now: Double := Seconds(AAlpha);
  Result.Now := Now;
  Result.Spin := SpinAt(Now);
  Result.Rate := RateAt(Now);
  Result.Charge := Risen(Now, WakeAt, LockAt);
  Result.Gyro := Risen(Now, 2.7, 3.7);
  Result.Lock := Risen(Now, 4.35, LockAt);
  Result.Fall := Bounded((Now - FallAt) / (DarkAt - FallAt));
  Result.Size := 1 - Power(Result.Fall, 2.2);
  Result.Smear := Bounded((Abs(Result.Rate) / BlurRate - BlurFrom) / BlurSpan);
  Result.Heat := Sqr(Result.Charge) * 0.75 + Result.Lock * 0.5;

  // It shudders at the last shot and again as it loads, and freezes locked
  var Shudder: Double := 1.3 * Risen(Now, LastShotAt, LastShotAt + 0.03) *
    (1 - Risen(Now, LastShotAt + 0.1, 1.4));
  Shudder := Shudder + 1.1 * Power(Result.Charge, 3) *
    (1 - Risen(Now, LockAt, LockAt + 0.12));
  if (Now > LockAt) and (Now < FallAt) then
    Shudder := Shudder + 0.35;
  Result.X := FHeart.X + Sin(Now * 97) * Shudder;
  Result.Y := FHeart.Y + Sin(Now * 83 + 1) * Shudder +
    Sag * (Risen(Now, LastShotAt, StillAt) - Risen(Now, WakeAt, RiseDone));

  // Each ring about an axis of its own, then both in one plane
  var Parted: Double := Now - 2.7;
  Result.Outer.Tilt := Mixed(Result.Gyro * (1.05 + 0.2 * Sin(Parted * 2.1)),
    LockedPose.Tilt, Result.Lock);
  Result.Outer.Head := Mixed(Result.Gyro * Parted * 2.3,
    FullTurn + LockedPose.Head, Result.Lock);
  Result.Inner.Tilt := Mixed(Result.Gyro * (-1.2 + 0.25 * Sin(Parted * 2.9)),
    LockedPose.Tilt, Result.Lock);
  Result.Inner.Head := Mixed(-Result.Gyro * Parted * 3.1,
    -FullTurn + LockedPose.Head, Result.Lock);
  Result.Field := FieldReach * Risen(Now, 2.95, 4.2) *
    (1 - Power(Result.Fall, 1.6)) *
    (1 + 0.02 * Sin(Now * 40) * (1 - Result.Lock));
end;

function TDiscScene.LightAt(AAlpha: Single): Double;
begin
  Result := 0;
  if not FRunning then
    Exit;
  var Now: Double := Seconds(AAlpha);
  if Now >= BurstAt then
    Result := 3 * Exp(-(Now - BurstAt) * 2.1) * (0.9 + 0.1 * Sin(Now * 61))
  else if Now < FallAt then
    Result := 0.75 * Risen(Now, BendAt, LockAt) * (0.85 + 0.15 * Sin(Now * 57));
end;

// ---------------------------------------------------------------------------
// The vortex and the bullets
// ---------------------------------------------------------------------------

function TDiscScene.Swallows(AX, AY: Double; var ADX, ADY: Double): Boolean;
begin
  Result := False;
  if not Pulls then
    Exit;
  var InX: Double := FHeart.X - AX;
  var InY: Double := FHeart.Y - AY;
  var Away: Double := Sqrt(InX * InX + InY * InY);
  if Away < SwallowRadius then
    Exit(True);
  if Away > PullReach then
    Exit;

  var Nearness: Double := 1 - Away / PullReach;
  var Grip: Double := PullGrip * Nearness * Risen(Seconds(0), WakeAt, VortexAt);
  var Wind: Double := FWay * Mixed(WindFar, WindNear, Nearness);
  var Inward: Double := Sqrt(1 - Wind * Wind);
  var Speed: Double := Sqrt(ADX * ADX + ADY * ADY);
  if Speed < SlowestCaught then
    Speed := SlowestCaught;
  ADX := Mixed(ADX, (InX * Inward + InY * Wind) / Away * Speed, Grip);
  ADY := Mixed(ADY, (InY * Inward - InX * Wind) / Away * Speed, Grip);
end;

// ---------------------------------------------------------------------------
// The ground under the blast
// ---------------------------------------------------------------------------

// What the heart itself is in, a wall it died against, is no ground
procedure TDiscScene.MeasureGround;
const
  ProbeStep = 2;
begin
  for var i := 0 to ColumnCount - 1 do
  begin
    var X: Double := (i + 0.5) * ColumnWidth;
    var Y: Double := FHeart.Y;
    while (Y < ScreenHeight) and FSolid(X, Y) do
      Y := Y + ProbeStep;
    while (Y < ScreenHeight) and not FSolid(X, Y) do
      Y := Y + ProbeStep;
    FGround[i] := Y;
  end;
end;

function TDiscScene.TryGroundAt(AX: Double; out AY: Double): Boolean;
begin
  AY := ScreenHeight;
  if (AX < 0) or (AX >= ColumnCount * ColumnWidth) then
    Exit(False);
  AY := FGround[Trunc(AX / ColumnWidth)];
  Result := AY < ScreenHeight;
end;

// ---------------------------------------------------------------------------
// The eye
// ---------------------------------------------------------------------------

procedure TDiscScene.DropEye;
begin
  FEyeX := FHeart.X;
  FEyeY := FHeart.Y;
  FEyeTurn := 0;
  FLastEyeX := FEyeX;
  FLastEyeY := FEyeY;
  FLastEyeTurn := 0;
  var Way: Double := FHero.X - FHeart.X;
  FEyeSpeedX := Sign(Way) * EnsureRange(Abs(Way) * EyeHaste, EyeSlowest, EyeFastest);
  FEyeSpeedY := -EyeToss;
end;

function TDiscScene.EyeStands: Boolean;
begin
  Result := FSolid(FEyeX, FEyeY + HubRadius + 0.5);
end;

// Lying or rolling, not in a hop: what it lies on takes it along
procedure TDiscScene.RideDeck;
begin
  if FEyeSpeedY <> 0 then
    Exit;
  var Way: TSdlFPoint := FFooting.Carry(FEyeX, FEyeY + HubRadius);
  FEyeX := FEyeX + Way.X;
  FEyeY := FEyeY + Way.Y;
end;

procedure TDiscScene.LandEye;
const
  // Finer than what a deck takes for standing on it
  UpStep = 0.25;
begin
  while FSolid(FEyeX, FEyeY + HubRadius) do
    FEyeY := FEyeY - UpStep;
  FEyeLands := FEyeSpeedY > LeastHop;
  FEyeSpeedY := -FEyeSpeedY * HopKeep;
  if Abs(FEyeSpeedY) < LeastHop then
    FEyeSpeedY := 0;
  FEyeSpeedX := FEyeSpeedX * HopGrip;
  // Each hop shorter the nearer he is, so as not to fly past him
  var Left: Double := Max(0.0, Abs(FHero.X - FEyeX) - ShortOfHero);
  if Abs(FEyeSpeedX) > Left * HopHaste then
    FEyeSpeedX := Sign(FEyeSpeedX) * Left * HopHaste;
end;

procedure TDiscScene.MoveEye(ASeconds: Double);
begin
  var Side: Double := Sign(FEyeSpeedX) * HubRadius;
  if FSolid(FEyeX + Side + FEyeSpeedX * ASeconds, FEyeY) then
    FEyeSpeedX := -FEyeSpeedX * HopKeep;
  FEyeX := FEyeX + FEyeSpeedX * ASeconds;
  FEyeTurn := FEyeTurn + FEyeSpeedX * ASeconds / HubRadius;

  if (FEyeSpeedY >= 0) and EyeStands then
  begin
    if FEyeSpeedY > 0 then
      LandEye;
    var Left: Double := Abs(FEyeSpeedX) - RollDrag * ASeconds;
    if FEyeSpeedY = 0 then
      FEyeSpeedX := Sign(FEyeSpeedX) * Max(Left, 0.0);
    if FEyeSpeedY = 0 then
      Exit;
  end;
  FEyeSpeedY := FEyeSpeedY + EyeGravity * ASeconds;
  FEyeY := FEyeY + FEyeSpeedY * ASeconds;
end;

procedure TDiscScene.TickEye;
begin
  FLastEyeX := FEyeX;
  FLastEyeY := FEyeY;
  FLastEyeTurn := FEyeTurn;
  if FEyeY > ScreenHeight + DiscSide then
    Exit;
  RideDeck;
  for var i := 1 to EyeSteps do
    MoveEye(1 / (SceneTicksPerSecond * EyeSteps));

  if FEyeRests then
    Exit;
  FEyeRests := (Abs(FEyeSpeedX) < StillSpeed) and (FEyeSpeedY = 0) and EyeStands;
  if FEyeRests then
    FEyeLooksAt := Max(BurstAt + EarliestLook, Seconds(0) + LookAfterRest);
end;

// Broken light on the way down; whole while it looks; failing at the end
function TDiscScene.EyeGlow(ANow: Double): Double;
begin
  var Beat: Integer := Trunc(ANow * 22);
  if ANow < FEyeLooksAt then
    Exit(0.35 * Ord(not FEyeRests and (Chance(Beat, 2, 2) > 0.5)));
  var GoesOutAt: Double := FEyeLooksAt + LookSeconds;
  if ANow > GoesOutAt then
    Exit(0);
  Result := Risen(ANow, FEyeLooksAt, FEyeLooksAt + LookOpens);
  if (ANow > GoesOutAt - DyingLook) and (Chance(Beat, 5, 5) <= 0.45) then
    Result := Result * 0.1;
end;

function TDiscScene.EyeAt(AAlpha: Single): TEyeState;
begin
  Result := Default(TEyeState);
  var Now: Double := Seconds(AAlpha);
  Result.Shown := FRunning and (Now >= BurstAt + EyeDropsAfter);
  if not Result.Shown then
    Exit;
  Result.X := Mixed(FLastEyeX, FEyeX, AAlpha);
  Result.Y := Mixed(FLastEyeY, FEyeY, AAlpha);
  if FEyeSpeedY = 0 then
    Result.Y := Result.Y + FFooting.Sway(FEyeX, FEyeY + HubRadius, AAlpha);
  Result.Turn := Mixed(FLastEyeTurn, FEyeTurn, AAlpha);
  Result.Glow := EyeGlow(Now);

  var LooksTill: Double := FEyeLooksAt + LookSeconds;
  if FEyeRests and (Now >= FEyeLooksAt) and (Now < LooksTill) then
    Result.Awake := Risen(Now, FEyeLooksAt, FEyeLooksAt + LookOpens);
  if FEyeRests then
  begin
    var Way: Double := Sqrt(Sqr(FHero.X - Result.X) + Sqr(FHero.Y - Result.Y)) + 1;
    Result.LookX := (FHero.X - Result.X) / Way * Result.Awake;
    Result.LookY := (FHero.Y - Result.Y) / Way * Result.Awake;
    Exit;
  end;
  Result.LookX := Cos(Result.Turn) * 0.5;
  Result.LookY := Sin(Result.Turn) * 0.5;
end;

end.
