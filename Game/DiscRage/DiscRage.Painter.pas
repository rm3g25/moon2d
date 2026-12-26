{
  DiscRage.Painter - the picture of TEK-R1's shell whirled off, gathered
  back by lightning and red-hot ever after (DiscRage.Scene): the blur of the
  whirl, the plates, the bolts, the two blasts, the heat between the plates,
  and the smoke while it is put together: whole, it smokes no more.

  The bare eye with its hub is the robot's own picture (Monsters.Disc);
  here is what goes round it. The smoke and the glow lie under the robot,
  the rest over it, so the caller draws in two halves.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscRage.Painter;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core, Render.Brush, Render.Strokes, DiscDeath.Fire, DiscDeath.Painter,
  DiscRage.Scene;

type
  TDiscRagePainter = class
  private const
    TrailLength = 48; // ticks
    SparkCount = 440;
    BreakSparks = 220; // of them, the shell's; the rest are the blaze's
  private type
    TSpark = record
      Way, Speed, Life, Width: Double;
      Ink: TInk;
    end;
  private
    FScene: TDiscRage;
    FArt: TDiscDeathArt;
    FStrokes: TStrokes;
    FTrail: array [0..TrailLength - 1] of TSdlFPoint;
    FTrailTicks: Integer;
    FSparks: array [0..SparkCount - 1] of TSpark;
    FSeat: TShellSeat;
    FNow: Double;
    FAlpha: Single;
    procedure DrawWhirl;
    procedure DrawTrail;
    procedure DrawPlateSmoke;
    procedure DrawSeams;
    procedure DrawPlate(AIndex: Integer; const APose: TPlatePose);
    procedure DrawPull(AIndex: Integer; const APose: TPlatePose);
    procedure DrawSeating(AIndex: Integer; const APose: TPlatePose);
    procedure DrawDrops;
    procedure DrawWake;
    function BeatShare: Double;
    function BeatLeft: Double;
    function TrailBack(ATicks: Double): TSdlFPoint;
    procedure DrawBreak;
    procedure DrawBlaze;
    procedure DrawRing(ASince, AReach, ASeconds, AWidth: Double);
    procedure DrawRays(ASince, AReach: Double);
    procedure DrawForks(ASince: Double);
    procedure DrawSparks(AFirst, ALast: Integer; ASince: Double);
    procedure DrawWakingEye;
  public
    // The textures and AScene must outlive it
    constructor Create(ARenderer: PSdlRenderer; AScene: TDiscRage;
      const AArt: TDiscDeathArt; ASeed: Cardinal);
    destructor Destroy; override;
    // Once per logic tick: where the robot has been
    procedure Tick(const ACenter: TSdlFPoint);
    procedure DrawUnder(const ASeat: TShellSeat; const AShake: TSdlPoint;
      AAlpha: Single);
    procedure DrawOver(const ASeat: TShellSeat; const AShake: TSdlPoint;
      AAlpha: Single);
  end;

implementation

uses
  System.Math, DiscDeath.Space, DiscDeath.Storm;

const
  HeatRed: TInk = (R: 1; G: 0.2; B: 0.07);
  HeatBright: TInk = (R: 1; G: 0.62; B: 0.3);
  Steam: TInk = (R: 0.4; G: 0.38; B: 0.4);

  RageFire: TFireInks = (
    First: (R: 1; G: 0.97; B: 0.88);
    Cool: (R: 1; G: 0.3; B: 0.09);
    Warm: (R: 1; G: 0.66; B: 0.2);
    Smoke: (R: 0.13; G: 0.11; B: 0.12));

  // Of the art's plate, units from the axis, and half its width, radians
  PlateInner = 5.6;
  PlateOuter = 17.6;
  PlateArtMiddle = 11.5;
  HalfPlate = 0.5;
  PlateSteps = 6;

  // The heart of the rage
  BeatSeconds = 0.48;

  TrailSeconds = 1.25;
  TicksPerSecond = 33;

constructor TDiscRagePainter.Create(ARenderer: PSdlRenderer; AScene: TDiscRage;
  const AArt: TDiscDeathArt; ASeed: Cardinal);
begin
  inherited Create;
  FScene := AScene;
  FArt := AArt;
  FStrokes := TStrokes.Create(ARenderer, AArt.Light);
  var Dice: TXorShift;
  Dice.Seed := ASeed or 1;
  for var i := 0 to SparkCount - 1 do
  begin
    FSparks[i].Way := Between(Dice, 0, FullTurn);
    FSparks[i].Speed := Between(Dice, 60, 640);
    if i < BreakSparks then
      FSparks[i].Speed := FSparks[i].Speed * 0.85;
    FSparks[i].Life := Between(Dice, 0.35, 1.35);
    FSparks[i].Width := Between(Dice, 0.5, 1.6);
    FSparks[i].Ink := HeatBright;
    if Dice.NextUnit < 0.45 then
      FSparks[i].Ink := EmberAmber;
  end;
end;

destructor TDiscRagePainter.Destroy;
begin
  FStrokes.Free;
  inherited;
end;

procedure TDiscRagePainter.Tick(const ACenter: TSdlFPoint);
begin
  FTrail[FTrailTicks mod TrailLength] := ACenter;
  Inc(FTrailTicks);
end;

// ---------------------------------------------------------------------------
// Under the robot
// ---------------------------------------------------------------------------

// A puff a tick off the hot iron, each rising from where the robot was
procedure TDiscRagePainter.DrawTrail;
begin
  for var i := Max(0, FTrailTicks - TrailLength) to FTrailTicks - 1 do
  begin
    var Born: Double := FNow - (FTrailTicks - 1 - i + FAlpha) / TicksPerSecond;
    var Share: Double := (FNow - Born) / TrailSeconds;
    if (Share <= 0) or (Share >= 1) or (Born < WakeAt) or (Born > BlazeAt) then
      Continue;
    var Size: Double := Mixed(0.55, 1.15, Risen(Born, FirstCatchAt, BlazeAt));
    var Thick: Double := 0.42 + 0.2 * Risen(Born, FirstCatchAt, FirstCatchAt + 0.2);
    var From: TSdlFPoint := FTrail[i mod TrailLength];
    var Side: Double := (18 + 44 * Share) * Size;
    var Cooled: Double := Bounded(0.35 + Share * 2.6);
    FStrokes.Picture(FArt.Smoke[i mod PuffShapes], False,
      From.X + 9 * Sin(i * 3.1) + 14 * Share, From.Y - 4 - 60 * Share, Side, Side,
      i + Share, HeatBright.Toward(Steam, Cooled),
      Thick * (1 - Share) * Bounded(Share * 8));
  end;
end;

// Off the plates while they fly free
procedure TDiscRagePainter.DrawPlateSmoke;
const
  PuffEvery = 0.12;
  PuffSeconds = 0.9;
  PuffsEach = 12;
begin
  if FNow > BlazeAt then
    Exit;
  for var i := 0 to ShellPlates - 1 do
    for var j := 0 to PuffsEach - 1 do
    begin
      var Born: Double := BreakAt + j * PuffEvery;
      var Share: Double := (FNow - Born) / PuffSeconds;
      if (Born > CatchAt(i)) or (Share <= 0) or (Share >= 1) then
        Continue;
      var Back: Double := (Born - FNow) * TicksPerSecond;
      var Was: TPlatePose := FScene.PlateAt(i, FSeat, FAlpha + Back);
      var Side: Double := 11 + 22 * Share;
      FStrokes.Picture(FArt.Smoke[(i + j) mod PuffShapes], False, Was.X + 3 * Share,
        Was.Y - 20 * Share, Side, Side, j, Steam, 0.5 * (1 - Share));
    end;
end;

// Where the robot was so many ticks before the frame
function TDiscRagePainter.TrailBack(ATicks: Double): TSdlFPoint;
begin
  var Back: Double := ATicks + 1 - FAlpha;
  var Whole: Integer := Trunc(Back);
  var Newer: Integer := Max(0, FTrailTicks - 1 - Whole);
  var Older: Integer := Max(0, Newer - 1);
  var Next: TSdlFPoint := FTrail[Newer mod TrailLength];
  var Last: TSdlFPoint := FTrail[Older mod TrailLength];
  Result.X := Mixed(Next.X, Last.X, Back - Whole);
  Result.Y := Mixed(Next.Y, Last.Y, Back - Whole);
end;

// The air it has flown through glows a moment after it, the more the faster
// it flew: hanging, it leaves none
procedure TDiscRagePainter.DrawWake;
const
  Steps = 7;
  FullStep = 5; // units a tick
  Brightest = 0.22;
begin
  var Newer: TSdlFPoint := TrailBack(0);
  for var i := 1 to Steps do
  begin
    var Older: TSdlFPoint := TrailBack(i);
    var Pace: Double := Bounded(Hypot(Newer.X - Older.X, Newer.Y - Older.Y) / FullStep);
    var Left: Double := 1 - i / (Steps + 1);
    FStrokes.Glow(Older.X, Older.Y, 14 + 26 * Left, HeatRed, Brightest * Left * Pace);
    Newer := Older;
  end;
end;

procedure TDiscRagePainter.DrawUnder(const ASeat: TShellSeat;
  const AShake: TSdlPoint; AAlpha: Single);
begin
  if not FScene.Running then
    Exit;
  FSeat := ASeat;
  FNow := FScene.Seconds(AAlpha);
  FAlpha := AAlpha;
  FStrokes.MoveTo(AShake.X, AShake.Y);
  if FNow > BlazeAt then
  begin
    // The red it throws about: a flood at the blaze, then a lamp's
    FStrokes.Glow(ASeat.X, ASeat.Y, 340, HeatRed, 0.8 * Exp(-(FNow - BlazeAt) * 2));
    FStrokes.Glow(ASeat.X, ASeat.Y, 150, HeatRed, 0.2);
    FStrokes.Glow(ASeat.X, ASeat.Y, 54, HeatRed, 0.5);
    DrawWake;
  end;
  DrawPlateSmoke;
  DrawTrail;
  FStrokes.Flush;
end;

// ---------------------------------------------------------------------------
// The shell
// ---------------------------------------------------------------------------

procedure TDiscRagePainter.DrawPlate(AIndex: Integer; const APose: TPlatePose);
var
  Pose: TRingPose;
  Corners: TStrokeQuad;
begin
  Pose.Tilt := APose.Tilt;
  Pose.Head := APose.Turn;
  var Middle: Double := (AIndex + 0.5) / ShellPlates * FullTurn;
  var Iron: TInk;
  Iron.R := 0.85 + APose.Heat * 0.3;
  Iron.G := 0.85;
  Iron.B := 0.88;
  var Glowing: TInk := HeatRed.Toward(HeatBright, Bounded(APose.Heat - 0.4));
  for var i := 0 to PlateSteps - 1 do
  begin
    for var j := 0 to 3 do
    begin
      var Radius: Double := PlateInner;
      if j in [1, 2] then
        Radius := PlateOuter;
      var Angle: Double := Middle - HalfPlate +
        (i + Ord(j > 1)) / PlateSteps * 2 * HalfPlate;
      var OffX: Double := Radius * Cos(Angle) - PlateArtMiddle * Cos(Middle);
      var OffY: Double := Radius * Sin(Angle) - PlateArtMiddle * Sin(Middle);
      var Place: TFlatPoint := Flattened(APose.X, APose.Y,
        OnRing(Sqrt(OffX * OffX + OffY * OffY), ArcTan2(OffY, OffX), Pose));
      Corners[j] := StrokeCorner(Place.X, Place.Y,
        0.5 + Cos(Angle) * Radius / DiscSide, 0.5 + Sin(Angle) * Radius / DiscSide);
    end;
    FStrokes.Quad(FArt.Skin.RimWorn, False, Corners, Iron, 1);
    FStrokes.Quad(FArt.Skin.RimWorn, True, Corners, Glowing, Bounded(APose.Heat));
  end;
end;

// How bright the seams are: 1 as a wave of heat leaves the eye, then less
// and less till the next
function TDiscRagePainter.BeatLeft: Double;
begin
  Result := 0;
  if FNow >= BlazeAt then
    Result := Exp(-3.5 * BeatShare);
end;

function TDiscRagePainter.BeatShare: Double;
begin
  Result := Frac((FNow - BlazeAt) / BeatSeconds);
end;

// Between the plates the inside shows, molten; with every beat a white wave
// runs along the seams from the hub to the rim and flares there
procedure TDiscRagePainter.DrawSeams;
const
  SeamFrom = 5;
  SeamTo = 18.5;
  WaveHalf = 3.5;
  WaveShare = 0.45; // of a beat, hub to rim
begin
  var Light: Double := Risen(FNow, BlazeAt - 0.2, BlazeAt);
  if Light <= 0 then
    Exit;
  var Wave: Double := Mixed(SeamFrom, SeamTo, BeatShare / WaveShare);
  var Flare: Double := Bounded(1 - Abs(BeatShare - WaveShare) / 0.3);
  for var i := 0 to ShellPlates - 1 do
  begin
    var Angle: Double := FSeat.Angle + i / ShellPlates * FullTurn;
    var AlongX: Double := Cos(Angle);
    var AlongY: Double := Sin(Angle);
    FStrokes.Streak(FSeat.X + AlongX * SeamFrom, FSeat.Y + AlongY * SeamFrom,
      FSeat.X + AlongX * SeamTo, FSeat.Y + AlongY * SeamTo, 4, HeatRed, Light);
    FStrokes.Streak(FSeat.X + AlongX * SeamFrom, FSeat.Y + AlongY * SeamFrom,
      FSeat.X + AlongX * SeamTo, FSeat.Y + AlongY * SeamTo, 2.2, HeatBright,
      Light * (0.6 + 0.4 * BeatLeft));
    if FNow < BlazeAt then
      Continue;
    var Tail: Double := Max(SeamFrom, Wave - WaveHalf);
    var Front: Double := Min(SeamTo, Wave + WaveHalf);
    if Tail < Front then
      FStrokes.Streak(FSeat.X + AlongX * Tail, FSeat.Y + AlongY * Tail,
        FSeat.X + AlongX * Front, FSeat.Y + AlongY * Front, 3, PureWhite, 1);
    FStrokes.Glow(FSeat.X + AlongX * SeamTo, FSeat.Y + AlongY * SeamTo, 6,
      HeatBright, 0.6 * Flare);
  end;
end;

procedure TDiscRagePainter.DrawPull(AIndex: Integer; const APose: TPlatePose);
begin
  if not APose.Caught then
    Exit;
  var Beat: Integer := Trunc(FNow * 28);
  DrawBolt(FStrokes, BoltOf(FSeat.X, FSeat.Y, APose.X, APose.Y, Beat * 7 + AIndex,
    0.55, HeatRed, 2), 0.95);
  DrawBolt(FStrokes, BoltOf(FSeat.X, FSeat.Y, APose.X, APose.Y,
    Beat * 11 + AIndex + 90, 0.35, HeatBright, 1), 0.6);
  FStrokes.Glow(APose.X, APose.Y, 17, HeatRed, 0.8);
  FStrokes.Glow(FSeat.X, FSeat.Y, 16, HeatRed, 0.6);
end;

// Home with a flash, and welded there
procedure TDiscRagePainter.DrawSeating(AIndex: Integer; const APose: TPlatePose);
const
  FlashSeconds = 0.2;
  WeldSeconds = 0.45;
  WeldSparks = 16;
begin
  var Since: Double := APose.SinceSeated;
  if (Since < 0) or (Since > 0.9) then
    Exit;
  if Since < FlashSeconds then
  begin
    var Left: Double := 1 - Since / FlashSeconds;
    FStrokes.Glow(APose.X, APose.Y, 30, HeatBright, Left * Left);
    FStrokes.Glow(APose.X, APose.Y, 9, PureWhite, Left);
  end;
  for var i := 0 to WeldSparks - 1 do
  begin
    var Dice: TXorShift := DiceOf(1300 + AIndex * 90 + i);
    var Angle: Double := Between(Dice, 0, FullTurn);
    var Speed: Double := Between(Dice, 40, 210);
    var Life: Double := Between(Dice, 0.25, 0.9);
    if Since > Life then
      Continue;
    var Was: Double := Max(0.0, Since - 0.03);
    FStrokes.Streak(APose.X + Cos(Angle) * Speed * Was,
      APose.Y + Sin(Angle) * Speed * Was + 110 * Was * Was,
      APose.X + Cos(Angle) * Speed * Since,
      APose.Y + Sin(Angle) * Speed * Since + 110 * Since * Since, 0.9, HeatBright,
      1 - Since / Life);
  end;
  if Since >= WeldSeconds then
    Exit;
  var Beat: Integer := Trunc(FNow * 30);
  var From: Double := FSeat.Angle +
    (AIndex + Chance(Beat, AIndex, 3)) * FullTurn / ShellPlates;
  DrawBolt(FStrokes, BoltOf(FSeat.X + Cos(From) * 7, FSeat.Y + Sin(From) * 7,
    FSeat.X + Cos(From + 0.9) * 18, FSeat.Y + Sin(From + 0.9) * 18,
    Beat * 5 + AIndex, 0.3, HeatRed), 0.9 * (1 - Since / WeldSeconds));
end;

// Molten iron off the rim: each drop parts from where the robot was then
procedure TDiscRagePainter.DrawDrops;
const
  DropCount = 16;
  DropSeconds = 0.75;
  Fall = 150;
  Shutter = 0.045; // seconds of the way a drop is seen along
begin
  for var i := 0 to DropCount - 1 do
  begin
    var Turns: Double := FNow / DropSeconds + i / DropCount;
    var Lap: Integer := Trunc(Turns);
    var Age: Double := Frac(Turns) * DropSeconds;
    if FNow - Age < BlazeAt then
      Continue;
    var From: TSdlFPoint := TrailBack(Age * TicksPerSecond);
    var Angle: Double := Chance(i, Lap, 81) * FullTurn;
    var Speed: Double := 15 + 35 * Chance(i, Lap, 82);
    var Was: Double := Max(0.0, Age - Shutter);
    var Left: Double := 1 - Age / DropSeconds;
    FStrokes.Streak(From.X + Cos(Angle) * (PlateOuter + Speed * Was),
      From.Y + Sin(Angle) * (PlateOuter + Speed * Was) + Fall * Was * Was,
      From.X + Cos(Angle) * (PlateOuter + Speed * Age),
      From.Y + Sin(Angle) * (PlateOuter + Speed * Age) + Fall * Age * Age, 1.5,
      HeatRed.Toward(HeatBright, Left), Left);
  end;
end;

// ---------------------------------------------------------------------------
// The blasts
// ---------------------------------------------------------------------------

procedure TDiscRagePainter.DrawSparks(AFirst, ALast: Integer; ASince: Double);
const
  Tail = 0.035; // seconds
  Drag = 1.9;
  Pull = 80;
begin
  for var i := AFirst to ALast do
  begin
    var Share: Double := ASince / FSparks[i].Life;
    if Share >= 1 then
      Continue;
    var Was: Double := Max(0.0, ASince - Tail);
    var Way: Double := FSparks[i].Speed * (1 - Exp(-Drag * ASince)) / Drag;
    var WayWas: Double := FSparks[i].Speed * (1 - Exp(-Drag * Was)) / Drag;
    var AlongX: Double := Cos(FSparks[i].Way);
    var AlongY: Double := Sin(FSparks[i].Way);
    FStrokes.Streak(FScene.Heart.X + AlongX * WayWas,
      FScene.Heart.Y + AlongY * WayWas + Pull * Was * Was,
      FScene.Heart.X + AlongX * Way,
      FScene.Heart.Y + AlongY * Way + Pull * ASince * ASince, FSparks[i].Width,
      PureWhite.Toward(FSparks[i].Ink, Bounded(Share * 3)), 1 - Share * Share);
  end;
end;

// The air struck: a circle, no plane this time
procedure TDiscRagePainter.DrawRing(ASince, AReach, ASeconds, AWidth: Double);
const
  Steps = 72;
var
  Crest, Wake: TStrokePath;
begin
  if (ASince < 0) or (ASince >= ASeconds) then
    Exit;
  var Share: Double := ASince / ASeconds;
  var Radius: Double := 10 + AReach * Settling(Share);
  SetLength(Crest, Steps + 1);
  SetLength(Wake, Steps + 1);
  for var i := 0 to Steps do
  begin
    var Angle: Double := i / Steps * FullTurn;
    var Torn: Double := 0.7 + 0.3 * Sin(Angle * 7 + Share * 4);
    Crest[i] := StrokePoint(FScene.Heart.X + Cos(Angle) * Radius,
      FScene.Heart.Y + Sin(Angle) * Radius, Torn);
    Wake[i] := StrokePoint(FScene.Heart.X + Cos(Angle) * Radius * 0.9,
      FScene.Heart.Y + Sin(Angle) * Radius * 0.9, Torn);
  end;
  var Light: Double := Power(1 - Share, 1.4);
  FStrokes.Line(Wake, AWidth * 4, HeatRed, Light * 0.5);
  FStrokes.Line(Crest, AWidth * 1.5, HeatBright, Light);
  FStrokes.Line(Crest, AWidth * 0.4, PureWhite, Light);
end;

procedure TDiscRagePainter.DrawRays(ASince, AReach: Double);
const
  RayCount = 26;
  RaySeconds = 0.5;
begin
  if ASince >= RaySeconds then
    Exit;
  var Left: Double := 1 - ASince / RaySeconds;
  for var i := 0 to RayCount - 1 do
  begin
    var Angle: Double := (i + Chance(i, 1, 19)) / RayCount * FullTurn;
    var Reach: Double := (0.25 + 0.75 * Chance(i, 2, 19)) * AReach *
      Settling(Bounded(ASince / 0.09));
    var Path: TStrokePath := [StrokePoint(FScene.Heart.X, FScene.Heart.Y),
      StrokePoint(FScene.Heart.X + Cos(Angle) * Reach,
      FScene.Heart.Y + Sin(Angle) * Reach, 0)];
    FStrokes.Line(Path, (2 + 7 * Chance(i, 3, 19)) * Left, HeatBright,
      0.8 * Power(Left, 1.5));
  end;
end;

procedure TDiscRagePainter.DrawForks(ASince: Double);
const
  ForkCount = 9;
  ForkSeconds = 0.45;
begin
  if ASince >= ForkSeconds then
    Exit;
  var Grown: Double := Settling(Bounded(ASince / 0.12));
  for var i := 0 to ForkCount - 1 do
  begin
    if Chance(i, Trunc(FNow * 40), 16) >= 1 - ASince * 1.6 then
      Continue;
    var Angle: Double := (i + Chance(i, 2, 12)) / ForkCount * FullTurn;
    var Reach: Double := (50 + 150 * Chance(i, 4, 14)) * Grown;
    DrawBolt(FStrokes, BoltOf(FScene.Heart.X + Cos(Angle) * 16,
      FScene.Heart.Y + Sin(Angle) * 16, FScene.Heart.X + Cos(Angle) * Reach,
      FScene.Heart.Y + Sin(Angle) * Reach, i * 37 + Trunc(FNow * 30), 0.6, HeatRed,
      2), 1 - ASince / ForkSeconds);
  end;
end;

// The rim runs together into a red ring that throws sparks off its edge
procedure TDiscRagePainter.DrawWhirl;
const
  ThrownSparks = 70;
  SparkSeconds = 0.32;
  Gusts = 5;
  GustSteps = 10;
var
  Gust: TStrokePath;
begin
  var Whirl: Double := FScene.WhirlOf(FAlpha);
  if Whirl <= 0 then
    Exit;
  var Blurred: Double := Risen(Whirl, 0.3, 0.65);
  var Heat: Double := Risen(Whirl, 0.25, 1);
  FStrokes.Glow(FSeat.X, FSeat.Y, 40 + 90 * Heat, HeatRed, 0.8 * Heat);
  FStrokes.Picture(FArt.Skin.RimBlur, False, FSeat.X, FSeat.Y, DiscSide, DiscSide, 0,
    PureWhite.Toward(HeatRed, 0.55 * Heat), Blurred);
  FStrokes.Picture(FArt.Skin.RimBlur, True, FSeat.X, FSeat.Y, DiscSide, DiscSide, 0,
    HeatRed.Toward(HeatBright, Heat * Heat), Heat);

  // The air it drags round with it
  SetLength(Gust, GustSteps + 1);
  for var i := 0 to Gusts - 1 do
  begin
    var Radius: Double := 20 + 5 * i;
    var Head: Double := i * 2.4 - FNow * 26;
    for var j := 0 to GustSteps do
      Gust[j] := StrokePoint(FSeat.X + Cos(Head + j * 0.16) * Radius,
        FSeat.Y + Sin(Head + j * 0.16) * Radius, 1 - j / GustSteps);
    FStrokes.Line(Gust, 1.6, HeatBright, 0.55 * Heat);
  end;

  for var i := 0 to ThrownSparks - 1 do
  begin
    var Turns: Double := FNow / SparkSeconds + i / ThrownSparks;
    var Age: Double := Frac(Turns);
    var Lap: Integer := Trunc(Turns);
    if Chance(i, Lap, 71) > Heat then
      Continue;
    var From: Double := Chance(i, Lap, 72) * FullTurn;
    var Speed: Double := (60 + 90 * Chance(i, Lap, 73)) * Age;
    // Off along the edge, the way the rim goes
    var AlongX: Double := Sin(From);
    var AlongY: Double := -Cos(From);
    var EdgeX: Double := FSeat.X + Cos(From) * PlateOuter;
    var EdgeY: Double := FSeat.Y + Sin(From) * PlateOuter;
    FStrokes.Streak(EdgeX + AlongX * Speed * 0.8, EdgeY + AlongY * Speed * 0.8,
      EdgeX + AlongX * Speed, EdgeY + AlongY * Speed, 1.1, HeatBright, 1 - Age);
  end;
end;

// The shell goes, and the fire of it hides how
procedure TDiscRagePainter.DrawBreak;
const
  LastsSeconds = 3;
  FlashSeconds = 0.4;
var
  Cloud: TFireCloud;
begin
  var Since: Double := FNow - BreakAt;
  if (Since < 0) or (Since > LastsSeconds) then
    Exit;
  Cloud.X := FScene.Heart.X;
  Cloud.Y := FScene.Heart.Y;
  Cloud.Since := Since;
  Cloud.Puffs := 96;
  Cloud.Scale := 0.85;
  Cloud.Number := 811;
  Cloud.Inks := RageFire;
  DrawFireCloud(FStrokes, FArt.Smoke, FArt.Fire, Cloud);
  DrawRays(Since, 260);
  DrawSparks(0, BreakSparks - 1, Since);
  DrawRing(Since, 300, 0.5, 8);
  DrawRing(Since - 0.07, 150, 0.5, 4);
  if Since >= FlashSeconds then
    Exit;
  var Left: Double := 1 - Since / FlashSeconds;
  FStrokes.Glow(FScene.Heart.X, FScene.Heart.Y, 340, EmberAmber, Power(Left, 3));
  FStrokes.Glow(FScene.Heart.X, FScene.Heart.Y, 130, PureWhite, Power(Left, 3));
end;

// The last plate sits, and it lets go of all it has
procedure TDiscRagePainter.DrawBlaze;
const
  LastsSeconds = 3;
  FlashSeconds = 0.5;
var
  Cloud: TFireCloud;
begin
  var Since: Double := FNow - BlazeAt;
  if (Since < 0) or (Since > LastsSeconds) then
    Exit;
  DrawForks(Since);
  DrawRays(Since, 350);
  Cloud.X := FScene.Heart.X;
  Cloud.Y := FScene.Heart.Y;
  Cloud.Since := Since;
  Cloud.Puffs := 96;
  Cloud.Scale := 1.0;
  Cloud.Number := 433;
  Cloud.Inks := RageFire;
  DrawFireCloud(FStrokes, FArt.Smoke, FArt.Fire, Cloud);
  DrawSparks(BreakSparks, SparkCount - 1, Since);
  DrawRing(Since, 420, 0.6, 9);
  DrawRing(Since - 0.09, 230, 0.6, 5);
  if Since >= FlashSeconds then
    Exit;
  var Left: Double := 1 - Since / FlashSeconds;
  FStrokes.Glow(FScene.Heart.X, FScene.Heart.Y, 420, HeatBright, Power(Left, 3));
  FStrokes.Glow(FScene.Heart.X, FScene.Heart.Y, 170, PureWhite, Power(Left, 4));
end;

// A lens catching the light it wakes with
procedure TDiscRagePainter.DrawWakingEye;
const
  FlareSeconds = 0.8;
begin
  var Since: Double := FNow - WakeAt;
  if (Since < 0) or (Since > FlareSeconds) then
    Exit;
  var Light: Double := Risen(Since, 0, 0.05) * Exp(-4 * Since);
  FStrokes.Picture(FArt.Light.Glow, True, FSeat.X, FSeat.Y, 260 * Light, 4, 0,
    LampRed, 0.9);
  FStrokes.Glow(FSeat.X, FSeat.Y, 44, LampRed, 0.8 * Light);
end;

procedure TDiscRagePainter.DrawOver(const ASeat: TShellSeat;
  const AShake: TSdlPoint; AAlpha: Single);
var
  Poses: array [0..ShellPlates - 1] of TPlatePose;
begin
  if not FScene.Running then
    Exit;
  FSeat := ASeat;
  FNow := FScene.Seconds(AAlpha);
  FAlpha := AAlpha;
  FStrokes.MoveTo(AShake.X, AShake.Y);
  DrawWhirl;
  if FNow >= BreakAt then
  begin
    DrawSeams;
    for var i := 0 to ShellPlates - 1 do
    begin
      Poses[i] := FScene.PlateAt(i, ASeat, AAlpha);
      DrawPlate(i, Poses[i]);
    end;
    for var i := 0 to ShellPlates - 1 do
    begin
      DrawPull(i, Poses[i]);
      DrawSeating(i, Poses[i]);
    end;
    DrawDrops;
    DrawWakingEye;
  end;
  DrawBreak;
  DrawBlaze;
  FStrokes.Flush;
end;

end.
