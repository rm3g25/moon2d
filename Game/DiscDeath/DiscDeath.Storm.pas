{
  DiscDeath.Storm - what TEK-R1 gathers about itself in its death
  (DiscDeath.Scene): the lines of its field and the orbits of light outside
  the iron, the vortex of smoke and motes, the lightning between the rings
  and out to the pads and the ground.

  All of it is laid out once, as the scene starts - when each mote sets
  off, from where, which spot an arc strikes - and then read off the clock:
  the same second shows the same storm. What passes behind the disc is
  drawn before it, the rest after: the caller asks for either half.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Storm;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core, Render.Brush, Render.Strokes, DiscDeath.Space, DiscDeath.Scene;

const
  PuffShapes = 4;

type
  TPuffPictures = array [0..PuffShapes - 1] of PSdlTexture;

  // Where the arcs may strike: points of the pads' and the ground's faces
  TStrikeSpots = TArray<TSdlFPoint>;

  TDiscStorm = class
  private const
    MoteCount = 900;
    PuffCount = 110;
  private type
    // Something the vortex takes: a mote or a puff of smoke
    TCaught = record
      Start, Life: Double; // seconds
      Radius: Double; // where it is caught
      Angle: Double;
      Lift: Double; // -1..1, off the plane
      Size: Double;
      Spin: Double;
      Ink: TInk;
    end;
    TArc = record
      Start, Life: Double;
      Spot: TSdlFPoint;
      Angle: Double; // of its foot on the rim
      Number: Integer;
    end;
  private
    FStrokes: TStrokes;
    FSmoke: TPuffPictures;
    FMotes: array [0..MoteCount - 1] of TCaught;
    FPuffs: array [0..PuffCount - 1] of TCaught;
    FArcs: TArray<TArc>;
    FState: TDiscState;
    procedure CatchMotes(var ADice: TXorShift);
    procedure CatchPuffs(var ADice: TXorShift);
    procedure LayArcs(const AHeart: TSdlFPoint; const ASpots: TStrikeSpots;
      var ADice: TXorShift);
    function Lean: TRingPose;
    function SpiralAt(const ACaught: TCaught; AShare: Double;
      const ALean: TRingPose; out ANear: Boolean): TFlatPoint;
    procedure DrawFieldLine(AIndex: Integer; ANear: Boolean);
    procedure DrawOrbit(ARadius: Double; const APose: TRingPose;
      ARate: Double; ANear: Boolean);
    procedure DrawVortex(ANear: Boolean);
    procedure DrawField(ANear: Boolean);
    procedure DrawShorts;
    procedure DrawSeams;
    procedure DrawArcs;
  public
    constructor Create(AStrokes: TStrokes; const ASmoke: TPuffPictures);
    // ASpots - the nearer the heart the earlier in the list
    procedure Gather(const AHeart: TSdlFPoint; const ASpots: TStrikeSpots;
      ASeed: Cardinal);
    procedure DrawBehind(const AState: TDiscState);
    procedure DrawBefore(const AState: TDiscState);
  end;

  // One discharge: its ends, the number its shape comes from
  TBolt = record
    FromX, FromY, ToX, ToY: Double;
    Number: Integer;
    Width: Double;
    Branches: Integer;
    Ink: TInk;
  end;

function BoltOf(AFromX, AFromY, AToX, AToY: Double; ANumber: Integer;
  AWidth: Double; const AInk: TInk; ABranches: Integer = 1): TBolt;
procedure DrawBolt(AStrokes: TStrokes; const ABolt: TBolt; AAlpha: Double);

implementation

uses
  System.Math;

const
  ShortsPerSecond = 22;
  SeamsPerSecond = 26;

  FieldLines = 16;
  FieldSteps = 26;
  OrbitSteps = 64;

  // The arcs reach farther as the field grows, units
  NearArcs = 95;
  FarArcs = 330;

// ---------------------------------------------------------------------------
// Bolts
// ---------------------------------------------------------------------------

function BoltOf(AFromX, AFromY, AToX, AToY: Double; ANumber: Integer;
  AWidth: Double; const AInk: TInk; ABranches: Integer): TBolt;
begin
  Result.FromX := AFromX;
  Result.FromY := AFromY;
  Result.ToX := AToX;
  Result.ToY := AToY;
  Result.Number := ANumber;
  Result.Width := AWidth;
  Result.Ink := AInk;
  Result.Branches := ABranches;
end;

// Every stretch broken in its middle, over and over, each time by less
function BrokenPath(const ABolt: TBolt; var ADice: TXorShift): TStrokePath;
const
  MostBreaks = 6;
  FirstThrow = 0.2; // of the length
  Calmer = 0.52;
  LeastThrow = 0.35;
begin
  Result := [StrokePoint(ABolt.FromX, ABolt.FromY), StrokePoint(ABolt.ToX, ABolt.ToY)];
  var Thrown: Double := FirstThrow *
    Sqrt(Sqr(ABolt.ToX - ABolt.FromX) + Sqr(ABolt.ToY - ABolt.FromY));
  for var i := 1 to MostBreaks do
  begin
    if Thrown <= LeastThrow then
      Exit;
    var Broken: TStrokePath;
    SetLength(Broken, 2 * Length(Result) - 1);
    Broken[0] := Result[0];
    for var j := 1 to High(Result) do
    begin
      var AlongX: Double := Result[j].X - Result[j - 1].X;
      var AlongY: Double := Result[j].Y - Result[j - 1].Y;
      var Way: Double := Sqrt(AlongX * AlongX + AlongY * AlongY) + 1E-6;
      var Aside: Double := Between(ADice, -Thrown, Thrown);
      Broken[2 * j - 1] := StrokePoint(
        Result[j - 1].X + AlongX / 2 - AlongY / Way * Aside,
        Result[j - 1].Y + AlongY / 2 + AlongX / Way * Aside);
      Broken[2 * j] := Result[j];
    end;
    Result := Broken;
    Thrown := Thrown * Calmer;
  end;
end;

procedure DrawBolt(AStrokes: TStrokes; const ABolt: TBolt; AAlpha: Double);
begin
  var Dice: TXorShift := DiceOf(ABolt.Number);
  var Path: TStrokePath := BrokenPath(ABolt, Dice);
  AStrokes.Line(Path, ABolt.Width * 5, ABolt.Ink, AAlpha * 0.28);
  AStrokes.Line(Path, ABolt.Width * 1.6, ABolt.Ink, AAlpha * 0.8);
  AStrokes.Line(Path, ABolt.Width * 0.6, PlasmaWhite, AAlpha);

  var Way: Double := Sqrt(Sqr(ABolt.ToX - ABolt.FromX) + Sqr(ABolt.ToY - ABolt.FromY));
  for var i := 1 to ABolt.Branches do
  begin
    var Root: TStrokePoint := Path[Trunc(Length(Path) * Between(Dice, 0.2, 0.8))];
    var Angle: Double := ArcTan2(ABolt.ToY - ABolt.FromY, ABolt.ToX - ABolt.FromX) +
      Between(Dice, -1, 1);
    var Reach: Double := Way * Between(Dice, 0.12, 0.32);
    DrawBolt(AStrokes, BoltOf(Root.X, Root.Y, Root.X + Cos(Angle) * Reach,
      Root.Y + Sin(Angle) * Reach, ABolt.Number * 3 + i, ABolt.Width * 0.55,
      ABolt.Ink, 0), AAlpha * 0.6);
  end;
end;

// One bolt in so many is violet
function InkOf(ANumber, AVioletEvery: Integer): TInk;
begin
  if ANumber mod AVioletEvery = 0 then
    Result := PlasmaViolet
  else
    Result := PlasmaBlue;
end;

// ---------------------------------------------------------------------------
// The storm laid out
// ---------------------------------------------------------------------------

constructor TDiscStorm.Create(AStrokes: TStrokes; const ASmoke: TPuffPictures);
begin
  inherited Create;
  FStrokes := AStrokes;
  FSmoke := ASmoke;
end;

procedure TDiscStorm.Gather(const AHeart: TSdlFPoint;
  const ASpots: TStrikeSpots; ASeed: Cardinal);
begin
  var Dice: TXorShift;
  Dice.Seed := ASeed or 1;
  CatchMotes(Dice);
  CatchPuffs(Dice);
  LayArcs(AHeart, ASpots, Dice);
end;

function MoteInk(var ADice: TXorShift): TInk;
begin
  if ADice.NextUnit < 0.13 then
    Exit(EmberAmber);
  if ADice.NextUnit < 0.2 then
    Exit(PlasmaViolet);
  if ADice.NextUnit < 0.5 then
    Exit(PlasmaWhite);
  Result := PlasmaBlue;
end;

// More of them the nearer the fall; none is left when the dark comes
procedure TDiscStorm.CatchMotes(var ADice: TXorShift);
begin
  for var i := 0 to MoteCount - 1 do
  begin
    FMotes[i].Start := VortexAt - 0.3 +
      (FallAt - VortexAt - 0.25) * Sqrt(ADice.NextUnit);
    FMotes[i].Life := Min(Between(ADice, 0.8, 1.6), DarkAt - 0.06 - FMotes[i].Start);
    FMotes[i].Radius := Between(ADice, 50, 300);
    FMotes[i].Angle := Between(ADice, 0, FullTurn);
    FMotes[i].Lift := Between(ADice, -1, 1);
    FMotes[i].Size := Between(ADice, 0.35, 1.1);
    FMotes[i].Spin := 0;
    FMotes[i].Ink := MoteInk(ADice);
  end;
end;

procedure TDiscStorm.CatchPuffs(var ADice: TXorShift);
const
  SmokeInk: TInk = (R: 0.13; G: 0.2; B: 0.34);
begin
  for var i := 0 to PuffCount - 1 do
  begin
    FPuffs[i].Start := VortexAt + 0.1 + (FallAt - VortexAt - 0.7) * ADice.NextUnit;
    FPuffs[i].Life := Between(ADice, 1, 1.7);
    FPuffs[i].Radius := Between(ADice, 90, 240);
    FPuffs[i].Angle := Between(ADice, 0, FullTurn);
    FPuffs[i].Lift := Between(ADice, -1, 1);
    FPuffs[i].Size := Between(ADice, 26, 60);
    FPuffs[i].Spin := Between(ADice, -2, 2);
    FPuffs[i].Ink := SmokeInk;
  end;
end;

// Rare at first and near, then one on the heels of another and all over
procedure TDiscStorm.LayArcs(const AHeart: TSdlFPoint;
  const ASpots: TStrikeSpots; var ADice: TXorShift);
var
  Arc: TArc;
begin
  FArcs := [];
  if ASpots = nil then
    Exit;
  var Now: Double := WakeAt + 0.55;
  while Now < FallAt - 0.05 do
  begin
    Arc.Start := Now;
    Arc.Life := Between(ADice, 0.06, 0.17);
    Arc.Spot := ASpots[Min(High(ASpots), Trunc(Length(ASpots) * ADice.NextUnit))];
    Arc.Angle := Between(ADice, 0, FullTurn);
    Arc.Number := Trunc(ADice.NextUnit * 60000);
    var Away: Double := Sqrt(Sqr(Arc.Spot.X - AHeart.X) + Sqr(Arc.Spot.Y - AHeart.Y));
    if Away < Mixed(NearArcs, FarArcs, Risen(Now, 2.6, 4.2)) then
      FArcs := FArcs + [Arc];
    Now := Now + Between(ADice, 0.03, 0.2) * Mixed(1.5, 0.45, Risen(Now, 2.6, 4.6));
  end;
end;

// ---------------------------------------------------------------------------
// The vortex
// ---------------------------------------------------------------------------

// Its plane goes down with the rings, to theirs
function TDiscStorm.Lean: TRingPose;
begin
  Result.Tilt := Mixed(0.62, LockedPose.Tilt, Risen(FState.Now, 3.1, LockAt));
  Result.Head := LockedPose.Head;
end;

// Slow far out, faster the nearer; AShare of its life is gone
function TDiscStorm.SpiralAt(const ACaught: TCaught; AShare: Double;
  const ALean: TRingPose; out ANear: Boolean): TFlatPoint;
begin
  var Left: Double := Sqrt(1 - Power(AShare, 1.7));
  var Radius: Double := ACaught.Radius * Left * (0.06 + 0.94 * Left) + 1.5;
  var Angle: Double := ACaught.Angle + 3.1 / (Radius / ACaught.Radius + 0.24) - 2.5;
  var Spot: TSpacePoint := OnRing(Radius, Angle, ALean);
  Spot.Y := Spot.Y + ACaught.Lift * Radius * 0.2;
  ANear := Spot.Z < 0;
  Result := Flattened(FState.X, FState.Y, Spot);
end;

procedure TDiscStorm.DrawVortex(ANear: Boolean);
const
  TailShare = 0.035; // of a mote's life
  FarLight = 0.65;
var
  IsNear: Boolean;
begin
  if (FState.Now < VortexAt - 0.3) or (FState.Now > DarkAt) then
    Exit;
  var Plane: TRingPose := Lean;
  for var i := 0 to PuffCount - 1 do
  begin
    var Share: Double := (FState.Now - FPuffs[i].Start) / FPuffs[i].Life;
    if (Share <= 0) or (Share >= 1) then
      Continue;
    var Place: TFlatPoint := SpiralAt(FPuffs[i], Share, Plane, IsNear);
    if IsNear <> ANear then
      Continue;
    var Side: Double := FPuffs[i].Size * (1 - Share * 0.75);
    FStrokes.Picture(FSmoke[i mod PuffShapes], False, Place.X, Place.Y, Side, Side,
      FPuffs[i].Spin * FState.Now, FPuffs[i].Ink,
      0.34 * Bounded(Share * 5) * (1 - Share));
  end;

  var Light: Double := FarLight;
  if ANear then
    Light := 1;
  for var i := 0 to MoteCount - 1 do
  begin
    var Share: Double := (FState.Now - FMotes[i].Start) / FMotes[i].Life;
    if (Share <= 0.01) or (Share >= 1) then
      Continue;
    var Place: TFlatPoint := SpiralAt(FMotes[i], Share, Plane, IsNear);
    if IsNear <> ANear then
      Continue;
    var Tail: TFlatPoint := SpiralAt(FMotes[i], Max(0.0, Share - TailShare), Plane,
      IsNear);
    FStrokes.Streak(Tail.X, Tail.Y, Place.X, Place.Y, FMotes[i].Size, FMotes[i].Ink,
      Bounded(Share * 6) * Light);
  end;
end;

// ---------------------------------------------------------------------------
// The field
// ---------------------------------------------------------------------------

// A line of a magnet from pole to pole, a pulse running along it. It turns
// about the poles, and stops when the rings lock
procedure TDiscStorm.DrawFieldLine(AIndex: Integer; ANear: Boolean);
const
  PoleGap = 0.16;
  VioletEvery = 5;
var
  Path: TStrokePath;
  Spot: TSpacePoint;
begin
  var Now: Double := FState.Now;
  var Around: Double := AIndex / FieldLines * FullTurn +
    Now * (1.1 + FState.Charge * 2.2) * (1 - FState.Lock) + FState.Lock * AIndex * 0.02;
  var Reach: Double := FState.Field * (0.55 + 0.45 * ((AIndex * 5) mod 7) / 6);
  var Sway: Double := 0.32 * (1 - FState.Lock);
  SetLength(Path, FieldSteps + 1);
  for var i := 0 to FieldSteps do
  begin
    var Along: Double := i / FieldSteps;
    var Polar: Double := PoleGap + (Pi - 2 * PoleGap) * Along;
    var Radius: Double := Reach * Sqr(Sin(Polar));
    var Aside: Double := Radius * Sin(Polar) * Cos(Around);
    var Up: Double := Radius * Cos(Polar) * 1.05;
    Spot.X := Aside * Cos(Sway) - Up * Sin(Sway);
    Spot.Y := Aside * Sin(Sway) + Up * Cos(Sway);
    Spot.Z := Radius * Sin(Polar) * Sin(Around);
    var Place: TFlatPoint := Flattened(FState.X, FState.Y, Spot);
    var Pulse: Double := Frac(Along * 1.4 - Now * 1.7 + AIndex * 0.37 + 16);
    var Bright: Double := 0;
    if (Spot.Z < 0) = ANear then
      Bright := (0.16 + 0.95 * Power(Pulse, 7)) * Mixed(0.6, 1, Ord(ANear));
    Path[i] := StrokePoint(Place.X, Place.Y, Bright);
  end;

  var Ink: TInk := InkOf(AIndex, VioletEvery);
  var Light: Double := 0.85 * Risen(Now, 2.95, 3.5) * (1 - 0.2 * FState.Fall);
  FStrokes.Line(Path, 2.6, Ink, Light * 0.35);
  FStrokes.Line(Path, 0.75, Ink.Toward(PlasmaWhite, 0.4), Light);
end;

// A ring of pure light outside the iron, brightest at a point that runs
procedure TDiscStorm.DrawOrbit(ARadius: Double; const APose: TRingPose;
  ARate: Double; ANear: Boolean);
var
  Path: TStrokePath;
begin
  SetLength(Path, OrbitSteps + 1);
  for var i := 0 to OrbitSteps do
  begin
    var Along: Double := i / OrbitSteps;
    var Spot: TSpacePoint := OnRing(ARadius * FState.Size, Along * FullTurn, APose);
    var Place: TFlatPoint := Flattened(FState.X, FState.Y, Spot);
    var Pulse: Double := Frac(Along - FState.Now * ARate * 1.6 + 16);
    Path[i] := StrokePoint(Place.X, Place.Y,
      (0.12 + Power(Pulse, 3)) * Ord((Spot.Z < 0) = ANear));
  end;
  var Light: Double := FState.Gyro * FState.Size;
  FStrokes.Line(Path, 2.2, PlasmaBlue, Light * 0.4);
  FStrokes.Line(Path, 0.6, PlasmaWhite, Light * 0.9);
end;

procedure TDiscStorm.DrawField(ANear: Boolean);
const
  LeastField = 1;
var
  Widest: TRingPose;
begin
  if (FState.Field < LeastField) or (FState.Now >= DarkAt) then
    Exit;
  // A line fails for an instant now and then; locked, hardly ever
  var Fails: Double := 0.1 * (1 - FState.Lock) + 0.02;
  for var i := 0 to FieldLines - 1 do
    if Chance(i, Trunc(FState.Now * 19), 5) >= Fails then
      DrawFieldLine(i, ANear);

  Widest.Tilt := Mixed(1.2, LockedPose.Tilt, FState.Lock);
  Widest.Head := Mixed(FState.Now * 1.3, LockedPose.Head, FState.Lock);
  DrawOrbit(RimRadius * 1.45, FState.Outer, 1, ANear);
  DrawOrbit(RimRadius * 1.95, FState.Inner, -1.4, ANear);
  DrawOrbit(RimRadius * 2.6, Widest, 0.8, ANear);
end;

// ---------------------------------------------------------------------------
// Lightning
// ---------------------------------------------------------------------------

// The struck iron shorts
procedure TDiscStorm.DrawShorts;
begin
  var Strength: Double := Risen(FState.Now, LastShotAt, LastShotAt + 0.05) *
    (1 - Risen(FState.Now, 1.2, 1.7));
  if Strength <= 0.05 then
    Exit;
  var Beat: Integer := Trunc(FState.Now * ShortsPerSecond);
  for var i := 0 to 2 do
  begin
    if Chance(Beat, i, 7) >= Strength * 0.8 then
      Continue;
    var From: Double := Chance(Beat, i, 8) * FullTurn;
    var Till: Double := From + 0.7;
    DrawBolt(FStrokes, BoltOf(FState.X + Cos(From) * 13, FState.Y + Sin(From) * 13,
      FState.X + Cos(Till) * 20, FState.Y + Sin(Till) * 20, Beat * 5 + i, 0.34,
      PlasmaBlue), 0.9);
  end;
end;

// Between the rings, across the gap they part by
procedure TDiscStorm.DrawSeams;
begin
  var Strength: Double := Risen(FState.Now, 2.15, 3);
  if (Strength <= 0.02) or (FState.Now >= FallAt) then
    Exit;
  var Beat: Integer := Trunc(FState.Now * SeamsPerSecond);
  for var i := 0 to 4 do
  begin
    if Chance(Beat, i, 17) >= Strength * 0.75 then
      Continue;
    var From: Double := Chance(Beat, i, 18) * FullTurn;
    var Till: Double := From + 1 + Chance(i, Beat, 2) * 1.6;
    var Root: TFlatPoint := Flattened(FState.X, FState.Y,
      OnRing(RimRadius * 1.05, From, FState.Outer));
    var Tip: TFlatPoint := Flattened(FState.X, FState.Y,
      OnRing(SplitRadius * 0.95, Till, FState.Inner));
    DrawBolt(FStrokes, BoltOf(Root.X, Root.Y, Tip.X, Tip.Y, Beat * 11 + i, 0.3,
      InkOf(i, 4)), Strength * 0.9);
  end;
end;

procedure TDiscStorm.DrawArcs;
begin
  for var i := 0 to High(FArcs) do
  begin
    var Share: Double := (FState.Now - FArcs[i].Start) / FArcs[i].Life;
    if (Share < 0) or (Share > 1) then
      Continue;
    var Root: TFlatPoint := Flattened(FState.X, FState.Y,
      OnRing(RimRadius, FArcs[i].Angle + FState.Now * 4, FState.Outer));
    var Light: Double := (1 - Share) *
      (0.7 + 0.3 * Chance(Trunc(FState.Now * 60), FArcs[i].Number, 1));
    var Spot: TSdlFPoint := FArcs[i].Spot;
    // It jumps to another shape twice in its life
    DrawBolt(FStrokes, BoltOf(Root.X, Root.Y, Spot.X, Spot.Y,
      FArcs[i].Number + Trunc(Share * 3), 0.5, InkOf(FArcs[i].Number, 6), 2), Light);
    FStrokes.Glow(Spot.X, Spot.Y, 16, PlasmaBlue, Light * 0.8);
    FStrokes.Glow(Spot.X, Spot.Y, 4, PlasmaWhite, Light);
  end;
end;

procedure TDiscStorm.DrawBehind(const AState: TDiscState);
begin
  FState := AState;
  DrawVortex(False);
  DrawField(False);
end;

procedure TDiscStorm.DrawBefore(const AState: TDiscState);
begin
  FState := AState;
  DrawVortex(True);
  DrawField(True);
  DrawShorts;
  DrawSeams;
  DrawArcs;
end;

end.
