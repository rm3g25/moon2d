{
  DiscDeath.Rings - the iron of TEK-R1 in its death (DiscDeath.Scene): the
  two rings of the rim as bands in depth, each on an axis of its own, the
  hub that faces the eye all along, the six plates the blast throws out,
  and the eye that rolls away.

  The pictures are the disc's own flat ones; the depth is all in where the
  corners of the bands stand. Nothing is sorted: a ring inside a ring
  hides in one order only - the far half of the outer, the far half of the
  inner, the hub, the near halves back.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Rings;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core, Render.Strokes, DiscDeath.Space, DiscDeath.Scene;

const
  PlateCount = 6;

type
  // The disc's pictures, each about its axis (the set boss1-disc)
  TDiscSkin = record
    Rim, RimWorn: PSdlTexture;
    RimBlur: PSdlTexture; // the ring turned so fast its segments are gone
    Core, CoreWorn: PSdlTexture;
    Iris: PSdlTexture;
  end;

  TDiscIron = class
  private type
    // One of the two rings: its band of the picture and how it turns
    TRing = record
      FromRadius, ToRadius: Double;
      HalfThick: Double;
      Pose: TRingPose;
      Way: Double; // of its turn against the rim's: 1 with it, -1 against
    end;
    TBandLook = record
      Texture: PSdlTexture;
      Turn: Double;
      Alpha: Double;
      Adds: Boolean;
      Ink: TInk;
    end;
  private
    FStrokes: TStrokes;
    FSkin: TDiscSkin;
    FState: TDiscState;
    procedure DrawBand(const ARing: TRing; ANear: Boolean; const ALook: TBandLook);
    procedure DrawEdge(const ARing: TRing; ANear: Boolean; ATurn: Double);
    procedure DrawRing(const ARing: TRing; ANear: Boolean);
    procedure DrawSharp(const ARing: TRing; ANear: Boolean; AAlpha: Double);
    procedure DrawHub(const AHero: TSdlFPoint);
    procedure DrawCrack;
    procedure DrawLamps;
    procedure DrawPlate(AIndex: Integer; ASince: Double);
  public
    constructor Create(AStrokes: TStrokes; const ASkin: TDiscSkin);
    // Whole, till the dark; AHero - what its eye is on
    procedure DrawDisc(const AState: TDiscState; const AHero: TSdlFPoint);
    // ASince - seconds since the blow
    procedure DrawPlates(const AHeart: TSdlFPoint; ASince: Double);
    procedure DrawEye(const AEye: TEyeState; ASince: Double);
    // The disc torn apart as a black shape
    procedure DrawTorn(const AHeart: TSdlFPoint; const AInk: TInk);
  end;

// Every other plate goes off on its way: the seconds since the blow; the
// rest never
function PlateGoesOff(AIndex: Integer; out ASince: Double): Boolean;
// Where a plate is on the frame ASince seconds after the blow
function PlateAt(AIndex: Integer; const AHeart: TSdlFPoint;
  ASince: Double): TFlatPoint;

implementation

uses
  System.Math;

const
  Segments = 48; // of a ring
  Wear = 0.75; // it dies as battered as a disc gets
  SmearSeen = 0.02;
  // The segments leave ghosts behind them while they still show
  GhostCount = 7;
  GhostsFromSeconds = 1 / 33; // the way of one tick

  PlateSteps = 8;
  PlateDrag = 0.7;
  PlateFall = 75;
  PlateTurnRate = 3.2;
  PlateTiltRate = 2.4;
  PlatesGone = 3.4;
  NearestPlate = -190; // flown past the eye

type
  TPlateFlight = record
    SpeedX, SpeedY, SpeedZ: Double; // units a second
    Turn: Double;
  end;

const
  PlateFlights: array [0..PlateCount - 1] of TPlateFlight = (
    (SpeedX: -250; SpeedY: -70; SpeedZ: -60; Turn: 1.3),
    (SpeedX: -150; SpeedY: -190; SpeedZ: 40; Turn: -2),
    (SpeedX: 95; SpeedY: -215; SpeedZ: -95; Turn: 1.7),
    (SpeedX: 250; SpeedY: -95; SpeedZ: 60; Turn: -1.4),
    (SpeedX: 190; SpeedY: 20; SpeedZ: -150; Turn: 2.3),
    (SpeedX: -190; SpeedY: 35; SpeedZ: -40; Turn: -1.8));

function PlateGoesOff(AIndex: Integer; out ASince: Double): Boolean;
begin
  ASince := 0.62 + AIndex * 0.13;
  Result := not Odd(AIndex);
end;

function PlateSpotAt(AIndex: Integer; ASince: Double): TSpacePoint;
begin
  var Way: Double := (1 - Exp(-PlateDrag * ASince)) / PlateDrag;
  Result.X := PlateFlights[AIndex].SpeedX * Way;
  Result.Y := PlateFlights[AIndex].SpeedY * Way + PlateFall * Sqr(ASince);
  Result.Z := PlateFlights[AIndex].SpeedZ * Way;
end;

function PlateAt(AIndex: Integer; const AHeart: TSdlFPoint;
  ASince: Double): TFlatPoint;
begin
  var Spot: TSpacePoint := PlateSpotAt(AIndex, ASince);
  var Depth: TSpacePoint;
  Depth.X := 0;
  Depth.Y := 0;
  Depth.Z := Spot.Z;
  Result := Flattened(AHeart.X + Spot.X, AHeart.Y + Spot.Y, Depth);
end;

// The point of the disc's picture ARadius from its axis
function PictureCorner(const APlace: TFlatPoint; ARadius,
  AAngle: Double): TStrokeCorner;
begin
  Result := StrokeCorner(APlace.X, APlace.Y,
    0.5 + Cos(AAngle) * ARadius / DiscSide, 0.5 + Sin(AAngle) * ARadius / DiscSide);
end;

constructor TDiscIron.Create(AStrokes: TStrokes; const ASkin: TDiscSkin);
begin
  inherited Create;
  FStrokes := AStrokes;
  FSkin := ASkin;
end;

// One half of a ring in one picture of it: the segments on ANear side of
// the axis. A ring that stands flat to the eye is near all round
procedure TDiscIron.DrawBand(const ARing: TRing; ANear: Boolean;
  const ALook: TBandLook);
var
  Corners: TStrokeQuad;
begin
  var Inner: Double := ARing.FromRadius * FState.Size;
  var Outer: Double := ARing.ToRadius * FState.Size;
  // Turned away from the eye it takes less light, its upper part more
  var Facing: Double := 0.72 + 0.28 * Abs(Cos(ARing.Pose.Tilt));
  for var i := 0 to Segments - 1 do
  begin
    var From: Double := i / Segments * FullTurn;
    var Till: Double := (i + 1) / Segments * FullTurn;
    var Middle: TSpacePoint := OnRing(1, (From + Till) / 2 + ALook.Turn, ARing.Pose);
    if (Middle.Z <= 0) <> ANear then
      Continue;
    Corners[0] := PictureCorner(Flattened(FState.X, FState.Y,
      OnRing(Inner, From + ALook.Turn, ARing.Pose)), ARing.FromRadius, From);
    Corners[1] := PictureCorner(Flattened(FState.X, FState.Y,
      OnRing(Outer, From + ALook.Turn, ARing.Pose)), ARing.ToRadius, From);
    Corners[2] := PictureCorner(Flattened(FState.X, FState.Y,
      OnRing(Outer, Till + ALook.Turn, ARing.Pose)), ARing.ToRadius, Till);
    Corners[3] := PictureCorner(Flattened(FState.X, FState.Y,
      OnRing(Inner, Till + ALook.Turn, ARing.Pose)), ARing.FromRadius, Till);
    FStrokes.Quad(ALook.Texture, ALook.Adds, Corners,
      ALook.Ink.Lit(Facing - 0.12 * Middle.Y), ALook.Alpha);
  end;
end;

// The thickness of the iron, seen as soon as the ring leans
procedure TDiscIron.DrawEdge(const ARing: TRing; ANear: Boolean; ATurn: Double);
const
  LeastLean = 0.08;
  EdgeInk: TInk = (R: 1; G: 1.02; B: 1.1);
  Inset = 0.985; // under the lip of the picture
  Notch = 8; // segments from groove to groove, two of them dark
var
  Corners: TStrokeQuad;
begin
  if Abs(Sin(ARing.Pose.Tilt)) <= LeastLean then
    Exit;
  var Radius: Double := ARing.ToRadius * Inset * FState.Size;
  var Half: Double := ARing.HalfThick * FState.Size;
  for var i := 0 to Segments - 1 do
  begin
    var From: Double := i / Segments * FullTurn + ATurn;
    var Till: Double := (i + 1) / Segments * FullTurn + ATurn;
    var Middle: TSpacePoint := OnRing(1, (From + Till) / 2, ARing.Pose);
    if (Middle.Z <= 0) <> ANear then
      Continue;
    for var j := 0 to 3 do
    begin
      var Angle: Double := From;
      if j in [1, 2] then
        Angle := Till;
      var Over: Double := Half;
      if j < 2 then
        Over := -Half;
      var Place: TFlatPoint := Flattened(FState.X, FState.Y,
        OnRing(Radius, Angle, ARing.Pose, Over));
      Corners[j] := StrokeCorner(Place.X, Place.Y, 0, 0);
    end;
    FStrokes.Quad(nil, False, Corners,
      EdgeInk.Lit(0.24 + 0.2 * Ord(i mod Notch < Notch - 2)), 1);
  end;
end;

// The segments themselves: while the rim blurs, each with its ghosts, the
// way of a tick behind it
procedure TDiscIron.DrawSharp(const ARing: TRing; ANear: Boolean; AAlpha: Double);
var
  Look: TBandLook;
begin
  Look.Adds := False;
  Look.Ink := PureWhite;
  var Ghosts: Integer := 1;
  if (FState.Smear > SmearSeen) and (FState.Smear < 1 - SmearSeen) then
    Ghosts := GhostCount;
  var Step: Double := FState.Rate * GhostsFromSeconds / Ghosts;
  for var i := 0 to Ghosts - 1 do
  begin
    Look.Turn := (FState.Spin - i * Step) * ARing.Way;
    Look.Texture := FSkin.Rim;
    Look.Alpha := AAlpha / (i + 1);
    DrawBand(ARing, ANear, Look);
    Look.Texture := FSkin.RimWorn;
    Look.Alpha := Look.Alpha * Wear;
    DrawBand(ARing, ANear, Look);
  end;
end;

procedure TDiscIron.DrawRing(const ARing: TRing; ANear: Boolean);
const
  LeastSharp = 0.01;
  LeastHeat = 0.02;
var
  Blur: TBandLook;
begin
  Blur.Texture := FSkin.RimBlur;
  Blur.Turn := 0;
  Blur.Alpha := 1;
  Blur.Adds := False;
  Blur.Ink := PureWhite;
  if FState.Smear > SmearSeen then
    DrawBand(ARing, ANear, Blur);
  var Sharp: Double := 1 - Power(FState.Smear, 1.5);
  if Sharp > LeastSharp then
    DrawSharp(ARing, ANear, Sharp);
  DrawEdge(ARing, ANear, FState.Spin * ARing.Way * Ord(FState.Smear < SmearSeen));

  if FState.Heat <= LeastHeat then
    Exit;
  Blur.Adds := True;
  Blur.Alpha := Bounded(FState.Heat * 1.1);
  Blur.Ink := PlasmaBlue.Toward(PlasmaWhite, FState.Heat * 0.7);
  DrawBand(ARing, ANear, Blur);
end;

// Dead between the shot and the waking; from then on the light of the eye
// goes from the lamp's red to the plasma's white
procedure TDiscIron.DrawHub(const AHero: TSdlFPoint);
const
  Beats = 30; // of the failing light, a second
begin
  var Side: Double := DiscSide * FState.Size;
  FStrokes.Picture(FSkin.Core, False, FState.X, FState.Y, Side, Side, 0, PureWhite, 1);
  FStrokes.Picture(FSkin.CoreWorn, False, FState.X, FState.Y, Side, Side, 0,
    PureWhite, Wear);

  var Wake: Double := Risen(FState.Now, WakeAt - 0.22, WakeAt);
  var Dead: Double := Risen(FState.Now, LastShotAt + 0.1, 1.3) * (1 - Wake);
  var Way: Double := Sqrt(Sqr(AHero.X - FState.X) + Sqr(AHero.Y - FState.Y)) + 1;
  var Slide: Double := 0.7 * (1 - Dead);
  var EyeX: Double := FState.X + (AHero.X - FState.X) / Way * Slide * FState.Size;
  var EyeY: Double := FState.Y + ((AHero.Y - FState.Y) / Way * Slide + Dead * 0.5) *
    FState.Size;
  var Open: Double := Side * Mixed(1, 0.82, Wake);
  FStrokes.Picture(FSkin.Iris, False, EyeX, EyeY, Open, Open, 0, PureWhite, 1);

  var Light: Double := (1 - Dead) * (0.6 + 0.4 * Wake);
  if (Dead > 0.05) and (Chance(Trunc(FState.Now * Beats), 1, 9) > 0.6) then
    Light := Light * 0.2;
  var Ink: TInk := LampRed.Toward(PlasmaWhite, Risen(FState.Now, 2.3, 3.4));
  FStrokes.Glow(EyeX, EyeY, (3.5 + Light * 7) * FState.Size, Ink, Light);
  FStrokes.Glow(EyeX, EyeY, 1.6 * FState.Size, PlasmaWhite, Light * 0.8);
end;

// Where the hero broke the rim: fire while the disc is dead, a blue leak
// when it loads
procedure TDiscIron.DrawCrack;
const
  CrackRadius = 12.6;
  CrackTurn = -0.42;
  CrackStep = 0.12;
begin
  if FState.Smear >= 0.6 then
    Exit;
  var Ink: TInk := EmberAmber;
  if FState.Now >= WakeAt then
    Ink := PlasmaBlue;
  for var i := 0 to 2 do
  begin
    var Spot: TFlatPoint := Flattened(FState.X, FState.Y, OnRing(CrackRadius,
      FState.Spin + CrackTurn + i * CrackStep, FState.Outer));
    FStrokes.Glow(Spot.X, Spot.Y, 2.6 + 0.6 * Sin(FState.Now * 31 + i * 2), Ink,
      0.5 * (1 - FState.Smear));
  end;
end;

// The two lamps in the wide seams go out with the rim
procedure TDiscIron.DrawLamps;
const
  LampRadius = 11.4;
begin
  if FState.Now >= WakeAt then
    Exit;
  var Fails: Double := 0.72 + 0.28 * Risen(FState.Now, LastShotAt, 1.4);
  if Chance(Trunc(FState.Now * 24), 3, 1) <= Fails then
    Exit;
  for var i := 0 to 1 do
  begin
    var Spot: TFlatPoint := Flattened(FState.X, FState.Y, OnRing(LampRadius,
      FState.Spin + FullTurn * (i / 2 - 1 / 4), FState.Outer));
    FStrokes.Glow(Spot.X, Spot.Y, 7, LampRed, 0.6);
    FStrokes.Glow(Spot.X, Spot.Y, 2, LampCore, 0.8);
  end;
end;

procedure TDiscIron.DrawDisc(const AState: TDiscState; const AHero: TSdlFPoint);
var
  Outer, Inner: TRing;
begin
  if AState.Now >= DarkAt then
    Exit;
  FState := AState;
  Outer.FromRadius := SplitRadius;
  Outer.ToRadius := 17.6;
  Outer.HalfThick := 1.5;
  Outer.Pose := AState.Outer;
  Outer.Way := 1;
  Inner.FromRadius := 5.4;
  Inner.ToRadius := SplitRadius;
  Inner.HalfThick := 1.1;
  Inner.Pose := AState.Inner;
  Inner.Way := 1 - 2 * AState.Gyro;

  DrawRing(Outer, False);
  DrawRing(Inner, False);
  DrawHub(AHero);
  DrawRing(Inner, True);
  DrawRing(Outer, True);
  DrawCrack;
  DrawLamps;
end;

// ---------------------------------------------------------------------------
// After the blow
// ---------------------------------------------------------------------------

// A sixth of the outer ring, thrown out whole and tumbling about its own
// middle: white, then red, then iron
procedure TDiscIron.DrawPlate(AIndex: Integer; ASince: Double);
const
  HeatInk: TInk = (R: 1; G: 0.75; B: 0.5);
  HalfPlate = 0.5; // radians
  PlateMiddle = 12.5;
  ArmorRim = 17;
var
  Pose: TRingPose;
  Corners: TStrokeQuad;
begin
  var Spot: TSpacePoint := PlateSpotAt(AIndex, ASince);
  if Spot.Z < NearestPlate then
    Exit;
  Pose.Tilt := PlateFlights[AIndex].Turn * ASince * PlateTiltRate;
  Pose.Head := PlateFlights[AIndex].Turn * ASince * PlateTurnRate;
  var Heat: Double := Exp(-ASince * 2.1);
  var Lit: Double := 0.8 * (0.3 + 0.7 * Abs(Cos(Pose.Tilt)));
  var Ink: TInk;
  Ink.R := Lit + Heat * 1.2;
  Ink.G := Lit + Heat * 0.75;
  Ink.B := Lit * 1.06 + Heat * 0.6;

  var Middle: Double := (AIndex + 0.5) * FullTurn / PlateCount - FullTurn / 4;
  for var i := 0 to PlateSteps - 1 do
  begin
    for var j := 0 to 3 do
    begin
      var Radius: Double := SplitRadius;
      if j in [1, 2] then
        Radius := ArmorRim;
      var Angle: Double := Middle - HalfPlate + (i + Ord(j > 1)) / PlateSteps;
      var OffX: Double := Radius * Cos(Angle) - PlateMiddle * Cos(Middle);
      var OffY: Double := Radius * Sin(Angle) - PlateMiddle * Sin(Middle);
      var Point: TSpacePoint := OnRing(Sqrt(OffX * OffX + OffY * OffY),
        ArcTan2(OffY, OffX), Pose);
      Point.Z := Point.Z + Spot.Z;
      Corners[j] := PictureCorner(Flattened(FState.X + Spot.X, FState.Y + Spot.Y,
        Point), Radius, Angle);
    end;
    FStrokes.Quad(FSkin.RimWorn, False, Corners, Ink, 1);
    FStrokes.Quad(FSkin.RimWorn, True, Corners, HeatInk, Heat);
  end;
end;

procedure TDiscIron.DrawPlates(const AHeart: TSdlFPoint; ASince: Double);
const
  // It is still there under the flash of its own blast
  FlashCovers = 0.03;
var
  GoesOff: Double;
begin
  if (ASince < 0) or (ASince > PlatesGone) then
    Exit;
  FState.X := AHeart.X;
  FState.Y := AHeart.Y;
  for var i := 0 to PlateCount - 1 do
  begin
    if PlateGoesOff(i, GoesOff) and (ASince > GoesOff + FlashCovers) then
      Continue;
    DrawPlate(i, ASince);
    var Place: TFlatPoint := PlateAt(i, AHeart, ASince);
    FStrokes.Glow(Place.X, Place.Y, 16 * Place.Scale, EmberAmber,
      0.7 * Exp(-ASince * 2.1));
  end;
end;

procedure TDiscIron.DrawEye(const AEye: TEyeState; ASince: Double);
begin
  if not AEye.Shown then
    Exit;
  var Hot: Double := Exp(-ASince * 1.6);
  var Ink: TInk;
  Ink.R := 0.8 + Hot;
  Ink.G := 0.8 + Hot * 0.2;
  Ink.B := 0.8;
  FStrokes.Picture(FSkin.CoreWorn, False, AEye.X, AEye.Y, DiscSide, DiscSide,
    AEye.Turn, Ink, 1);
  var IrisX: Double := AEye.X + AEye.LookX;
  var IrisY: Double := AEye.Y + AEye.LookY;
  var Open: Double := DiscSide * Mixed(0.8, 1, AEye.Awake);
  FStrokes.Picture(FSkin.Iris, False, IrisX, IrisY, Open, Open, 0, PureWhite, 1);
  FStrokes.Glow(AEye.X, AEye.Y, 13, EmberAmber, Hot * 0.8);
  FStrokes.Glow(IrisX, IrisY, 14, LampRed, AEye.Glow);
  FStrokes.Glow(IrisX, IrisY, 5, LampRed, AEye.Glow);
  FStrokes.Glow(IrisX, IrisY, 2, LampCore, AEye.Glow);
end;

procedure TDiscIron.DrawTorn(const AHeart: TSdlFPoint; const AInk: TInk);
const
  ThrownOut = 9;
  HalfPlate = 0.42;
  ArmorRim = 18;
var
  Corners: TStrokeQuad;
begin
  for var i := 0 to PlateCount - 1 do
  begin
    var Middle: Double := i / PlateCount * FullTurn + 0.4;
    for var j := 0 to 3 do
    begin
      var Radius: Double := SplitRadius;
      if j in [1, 2] then
        Radius := ArmorRim;
      var Angle: Double := Middle - HalfPlate + 2 * HalfPlate * Ord(j > 1);
      Corners[j] := StrokeCorner(
        AHeart.X + Cos(Middle) * ThrownOut + Cos(Angle) * Radius,
        AHeart.Y + Sin(Middle) * ThrownOut + Sin(Angle) * Radius, 0, 0);
    end;
    FStrokes.Quad(nil, False, Corners, AInk, 1);
  end;
  FStrokes.Picture(FSkin.Core, False, AHeart.X, AHeart.Y, DiscSide * 1.1,
    DiscSide * 1.1, 0, AInk, 1);
end;

end.
