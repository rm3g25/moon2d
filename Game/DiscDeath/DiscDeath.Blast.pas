{
  DiscDeath.Blast - the blow TEK-R1 ends with (DiscDeath.Scene) and what
  comes right before it: the field gone into a point as a tube switched
  off, a line, a dot; then the rays, the two beams out of the poles, the
  fire and its smoke with a storm left inside, three plates that go off on
  their way, the dust the wave drives off the ground and the wave itself
  in the plane the rings had locked in.

  Its numbers come from the seconds since the blow and from dice that
  answer the same every time (DiscDeath.Space): nothing is kept between
  two frames but the sparks laid out at the start.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Blast;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core, Render.Brush, Render.Strokes, DiscDeath.Space, DiscDeath.Scene,
  DiscDeath.Storm;

type
  TDiscBlast = class
  private const
    SparkCount = 620;
  private type
    TSpark = record
      Start, Life: Double; // seconds since the blow
      SpeedX, SpeedY: Double; // units a second
      Width: Double;
      Ink: TInk;
    end;
    // A ball of fire: where, since when, how many puffs and how large
    TCloud = record
      X, Y: Double;
      Since: Double;
      Puffs: Integer;
      Scale: Double;
      Number: Integer;
    end;
    // One puff of it at one moment
    TPuff = record
      X, Y, Side, Turn: Double;
      Share: Double; // of its life gone
      Hot, Cold: Double; // 0..1
      Warm: Boolean;
    end;
  private
    FStrokes: TStrokes;
    FSmoke, FFire: TPuffPictures;
    FGlow: PSdlTexture;
    FScene: TDiscScene;
    FSparks: array [0..SparkCount - 1] of TSpark;
    FNow: Double;
    FSince: Double;
    FX, FY: Double;
    function TryPuff(const ACloud: TCloud; AIndex: Integer; out APuff: TPuff): Boolean;
    procedure DrawCloud(const ACloud: TCloud);
    procedure DrawPoint;
    procedure DrawRays;
    procedure DrawBeams;
    procedure DrawFoot(AX, AY, ABeam: Double);
    procedure DrawFire;
    procedure DrawStormInside;
    procedure DrawForks;
    procedure DrawPlateBlasts;
    procedure DrawDust;
    procedure DrawWave;
    procedure DrawSparks;
  public
    // AScene must outlive it: it is asked for the heart and the ground
    constructor Create(AStrokes: TStrokes; AScene: TDiscScene; const ASmoke,
      AFire: TPuffPictures; AGlow: PSdlTexture);
    procedure Prime(ASeed: Cardinal);
    procedure Draw(ANow: Double);
    // The white the blow leaves in the eye, over everything
    procedure DrawAfterglow(ANow: Double);
  end;

implementation

uses
  System.Math, Game.Space, DiscDeath.Rings;

const
  // The ring of the wave goes with the bend's own (Game.Upheaval)
  WaveStart = 4;
  WaveRange = 630;
  WaveHaste = 1.5;

  RaysSeconds = 0.7;
  BeamSeconds = 0.85;

constructor TDiscBlast.Create(AStrokes: TStrokes; AScene: TDiscScene;
  const ASmoke, AFire: TPuffPictures; AGlow: PSdlTexture);
begin
  inherited Create;
  FStrokes := AStrokes;
  FScene := AScene;
  FSmoke := ASmoke;
  FFire := AFire;
  FGlow := AGlow;
end;

procedure TDiscBlast.Prime(ASeed: Cardinal);
begin
  var Dice: TXorShift;
  Dice.Seed := ASeed or 1;
  for var i := 0 to SparkCount - 1 do
  begin
    var Angle: Double := Between(Dice, 0, FullTurn);
    var Speed: Double := Between(Dice, 70, 760);
    FSparks[i].Start := Between(Dice, 0, 0.05);
    FSparks[i].Life := Between(Dice, 0.5, 1.9);
    FSparks[i].SpeedX := Cos(Angle) * Speed;
    FSparks[i].SpeedY := Sin(Angle) * Speed * 0.75 - 40;
    FSparks[i].Width := Between(Dice, 0.5, 1.7);
    FSparks[i].Ink := EmberAmber;
    if Dice.NextUnit < 0.55 then
      FSparks[i].Ink := PlasmaBlue;
  end;
end;

// ---------------------------------------------------------------------------
// Fire
// ---------------------------------------------------------------------------

// Thrown out of a point and stopped by the air, then rising
function TDiscBlast.TryPuff(const ACloud: TCloud; AIndex: Integer;
  out APuff: TPuff): Boolean;
begin
  var Dice: TXorShift := DiceOf(AIndex * 97 + ACloud.Number);
  var Angle: Double := Between(Dice, 0, FullTurn);
  var Thrown: Double := Sqrt(Dice.NextUnit);
  var Speed: Double := (22 + 128 * Thrown) * ACloud.Scale;
  var Age: Double := ACloud.Since - Between(Dice, 0, 0.05) * ACloud.Scale;
  var Life: Double := 0.55 + 1.75 * Dice.NextUnit * (1.1 - Thrown * 0.5);
  if ACloud.Scale < 1 then
    Life := Life * 0.55;
  APuff.Share := Age / Life;
  Result := (APuff.Share > 0) and (APuff.Share < 1);
  if not Result then
    Exit;

  var Way: Double := 1 - Exp(-5.2 * Age);
  var Ragged: Double := 1 + 0.35 * Sin(Angle * 5 + ACloud.Number);
  APuff.X := ACloud.X + Cos(Angle) * Speed * Way * Ragged;
  APuff.Y := ACloud.Y + Sin(Angle) * Speed * Way * Ragged * 0.86 -
    Sqr(Age) * 9 * ACloud.Scale - Age * 5;
  APuff.Side := Between(Dice, 30, 76) * ACloud.Scale *
    (0.42 + 0.95 * Way + 0.35 * APuff.Share);
  APuff.Hot := Bounded(1 - Age * (2.4 + 3 * Thrown) / (0.62 * Life));
  APuff.Cold := Risen(APuff.Share, 0.2, 0.62);
  APuff.Warm := AIndex mod 3 = 0;
  APuff.Turn := Between(Dice, 0, 6) + Age * Between(Dice, -0.8, 0.8);
end;

// All the smoke, then all the light on it: two calls to the card a shape,
// not two a puff
procedure TDiscBlast.DrawCloud(const ACloud: TCloud);
const
  FirstWhite: TInk = (R: 0.9; G: 0.96; B: 1);
  ColdSmoke: TInk = (R: 0.1; G: 0.115; B: 0.16);
var
  Puff: TPuff;
begin
  for var Lit := 0 to 1 do
    for var i := 0 to ACloud.Puffs - 1 do
    begin
      if not TryPuff(ACloud, i, Puff) then
        Continue;
      var Ink: TInk := PlasmaBlue;
      if Puff.Warm then
        Ink := EmberAmber;
      Ink := Ink.Toward(FirstWhite, Puff.Hot).Toward(ColdSmoke, Puff.Cold);
      if Lit = 0 then
        FStrokes.Picture(FSmoke[i mod PuffShapes], False, Puff.X, Puff.Y, Puff.Side,
          Puff.Side, Puff.Turn, Ink.Lit(1.15), 0.74 * Power(1 - Puff.Share, 0.75))
      else
        FStrokes.Picture(FFire[i mod PuffShapes], True, Puff.X, Puff.Y,
          Puff.Side * 0.92, Puff.Side * 0.92, -Puff.Turn, Ink,
          Mixed(0.42, 0.2, Puff.Hot) * (1 - Puff.Share) * (1 - Puff.Cold));
    end;
end;

procedure TDiscBlast.DrawFire;
const
  FlashSeconds = 0.75;
var
  Cloud: TCloud;
begin
  if FSince < FlashSeconds then
  begin
    var Left: Double := 1 - FSince / FlashSeconds;
    FStrokes.Glow(FX, FY, 330 * (1 + FSince), PlasmaWhite, Power(Left, 3));
    FStrokes.Glow(FX, FY, 150, PureWhite, Power(Left, 4));
  end;
  Cloud.X := FX;
  Cloud.Y := FY;
  Cloud.Since := FSince;
  Cloud.Puffs := 150;
  Cloud.Scale := 1;
  Cloud.Number := 97;
  DrawCloud(Cloud);
end;

procedure TDiscBlast.DrawPlateBlasts;
var
  Cloud: TCloud;
  GoesOff: Double;
begin
  Cloud.Puffs := 16;
  Cloud.Scale := 0.36;
  for var i := 0 to PlateCount - 1 do
  begin
    if not PlateGoesOff(i, GoesOff) then
      Continue;
    Cloud.Since := FSince - GoesOff;
    if (Cloud.Since < 0) or (Cloud.Since > 1.5) then
      Continue;
    var Place: TFlatPoint := PlateAt(i, FScene.Heart, GoesOff);
    Cloud.X := Place.X;
    Cloud.Y := Place.Y;
    Cloud.Number := 300 + i * 40;
    FStrokes.Glow(Place.X, Place.Y, 70, PlasmaWhite,
      Sqr(1 - Bounded(Cloud.Since / 0.22)));
    DrawCloud(Cloud);
  end;
end;

// ---------------------------------------------------------------------------
// Light
// ---------------------------------------------------------------------------

// A tube switched off: a line, a dot, and the dot waits
procedure TDiscBlast.DrawPoint;
const
  LineAt = FallAt + 0.18;
  LineSeconds = 0.13;
begin
  if FNow < LineAt then
    Exit;
  var Shrunk: Double := Bounded((FNow - LineAt) / LineSeconds);
  var Width: Double := 170 * Sqr(1 - Shrunk) + 1.2;
  var Beat: Double := 1;
  if FNow > DarkAt + 0.25 then
    Beat := 0.8 + 0.2 * Sin(FNow * 90);
  FStrokes.Picture(FGlow, True, FX, FY, Width * 2.2, 5, 0, PlasmaWhite,
    (1 - Shrunk) * 0.9);
  FStrokes.Picture(FGlow, True, FX, FY, Width * 1.6, 1.4, 0, PureWhite, 1 - Shrunk);
  FStrokes.Glow(FX, FY, 5 + 4 * (1 - Shrunk), PlasmaBlue, Beat * 0.8);
  FStrokes.Glow(FX, FY, 1.6, PureWhite, Beat);
end;

// The light gets out between the plates before the fire does
procedure TDiscBlast.DrawRays;
const
  RayCount = 30;
  RayInk: TInk = (R: 0.7; G: 0.88; B: 1);
begin
  if FSince >= RaysSeconds then
    Exit;
  var Left: Double := 1 - FSince / RaysSeconds;
  for var i := 0 to RayCount - 1 do
  begin
    var Drift: Double := FSince * 0.25 * (1 - 2 * Ord(not Odd(i)));
    var Angle: Double := i / RayCount * FullTurn + Chance(i, 1, 9) * 0.3 + Drift;
    var Reach: Double := (120 + 330 * Chance(i, 2, 9)) * Settling(Bounded(FSince / 0.12));
    var Path: TStrokePath := [StrokePoint(FX, FY), StrokePoint(
      FX + Cos(Angle) * Reach, FY + Sin(Angle) * Reach, 0)];
    FStrokes.Line(Path, (2 + 6 * Chance(i, 3, 9)) * Left, RayInk,
      0.7 * Power(Left, 1.6));
  end;
end;

// What the lower beam found: a burning spot and what it throws up
procedure TDiscBlast.DrawFoot(AX, AY, ABeam: Double);
const
  SparkInk: TInk = (R: 1; G: 0.8; B: 0.5);
  FootSparks = 46;
  FootPull = 190;
  Tail = 0.03; // seconds
begin
  var Burn: Double := Exp(-FSince * 1.1);
  var Ink: TInk := PlasmaWhite;
  if FSince > 0.5 then
    Ink := EmberAmber;
  FStrokes.Glow(AX, AY - 4, 70 * ABeam + 18 * Burn, Ink, Bounded(ABeam + Burn * 0.7));
  for var i := 0 to FootSparks - 1 do
  begin
    var Dice: TXorShift := DiceOf(i * 71 + 2);
    var Age: Double := FSince - Between(Dice, 0.04, 0.74);
    var Life: Double := Between(Dice, 0.3, 1);
    var SpeedX: Double := Between(Dice, -150, 150);
    var SpeedY: Double := Between(Dice, -280, -70);
    if (Age < 0) or (Age > Life) then
      Continue;
    var Rise: Double := SpeedY * Age + FootPull * Sqr(Age);
    if Rise > 4 then
      Continue;
    var Was: Double := Max(0.0, Age - Tail);
    FStrokes.Streak(AX + SpeedX * Was, AY - 4 + SpeedY * Was + FootPull * Sqr(Was),
      AX + SpeedX * Age, AY - 4 + Rise, 1, SparkInk, 1 - Age / Life);
  end;
end;

// Out of the poles of the plane the rings had locked in. The lower one
// finds the ground, unless it is a pit that lies there
procedure TDiscBlast.DrawBeams;
const
  BeamReach = 420;
var
  GroundY: Double;
begin
  var Pole: TSpacePoint := OnRing(0, 0, LockedPose, 1);
  // Straight up on the frame is a Y less than nothing
  if Pole.Y > 0 then
  begin
    Pole.X := -Pole.X;
    Pole.Y := -Pole.Y;
  end;
  var Beam: Double := 0;
  if FSince < BeamSeconds then
    Beam := Power(1 - FSince / BeamSeconds, 1.4) * (1 + 0.18 * Sin(FSince * 95));

  var Found: Boolean := FScene.TryGroundAt(FX, GroundY);
  var FootX: Double := FX - Pole.X * (GroundY - FY) / -Pole.Y;
  Found := Found and FScene.TryGroundAt(FootX, GroundY);
  FootX := FX - Pole.X * (GroundY - FY) / -Pole.Y;

  if Beam > 0 then
  begin
    var Grown: Double := Settling(Bounded(FSince / 0.05));
    var Down: Double := (GroundY - FY) / -Pole.Y;
    for var i := 0 to 1 do
    begin
      var Reach: Double := Grown * BeamReach;
      if i = 1 then
        Reach := -Grown * Down;
      var Path: TStrokePath := [StrokePoint(FX, FY),
        StrokePoint(FX + Pole.X * Reach, FY + Pole.Y * Reach)];
      FStrokes.Line(Path, 34 * Beam, PlasmaBlue, 0.45);
      FStrokes.Line(Path, 14 * Beam, PlasmaBlue, 0.9);
      FStrokes.Line(Path, 6 * Beam, PureWhite, 1);
    end;
  end;
  if Found and (FSince > 0.04) then
    DrawFoot(FootX, GroundY, Beam);
end;

// Lightning thrown out ahead of the fire
procedure TDiscBlast.DrawForks;
const
  ForkCount = 11;
begin
  if (FSince <= 0.02) or (FSince >= 0.5) then
    Exit;
  var Grown: Double := Settling(Bounded(FSince / 0.16));
  for var i := 0 to ForkCount - 1 do
  begin
    if Chance(i, Trunc(FNow * 40), 6) >= 1 - FSince * 1.7 then
      Continue;
    var Angle: Double := i / ForkCount * FullTurn + Chance(i, 2, 2);
    var AlongX: Double := Cos(Angle) * (60 + 240 * Chance(i, 4, 4)) * Grown;
    var AlongY: Double := Sin(Angle) * (60 + 240 * Chance(i, 4, 4)) * Grown * 0.8;
    var Ink: TInk := PlasmaBlue;
    if i mod 3 = 0 then
      Ink := PlasmaViolet;
    DrawBolt(FStrokes, BoltOf(FX + AlongX * 0.25, FY + AlongY * 0.25, FX + AlongX,
      FY + AlongY, i * 31 + Trunc(FNow * 30), 0.6, Ink, 2), 1 - FSince * 2);
  end;
end;

// What is left of the field goes on inside the smoke
procedure TDiscBlast.DrawStormInside;
const
  StormFrom = 0.45;
  StormTill = 2.4;
begin
  if (FSince <= StormFrom) or (FSince >= StormTill) then
    Exit;
  var Beat: Integer := Trunc(FNow * 13);
  for var i := 0 to 3 do
  begin
    if Chance(Beat, i, 41) >= 0.42 * (1 - (FSince - StormFrom) / 2) then
      Continue;
    var Angle: Double := Chance(Beat, i, 42) * FullTurn;
    var Away: Double := 14 + 46 * Chance(Beat, i, 43);
    var X: Double := FX + Cos(Angle) * Away;
    var Y: Double := FY - 10 * FSince + Sin(Angle) * Away * 0.8;
    var Ink: TInk := PlasmaBlue;
    if i = 0 then
      Ink := PlasmaViolet;
    FStrokes.Glow(X, Y, 34, Ink, 0.55);
    DrawBolt(FStrokes, BoltOf(X, Y, X + 60 * (Chance(Beat, i, 44) - 0.5),
      Y + 60 * (Chance(Beat, i, 45) - 0.5), Beat * 9 + i, 0.34, Ink), 0.8);
  end;
end;

// ---------------------------------------------------------------------------
// The wave
// ---------------------------------------------------------------------------

// Off the ground under the blast, away from the heart as the wave comes
procedure TDiscBlast.DrawDust;
const
  DustCount = 34;
  DustReach = 200; // units either side
  DustInk: TInk = (R: 0.34; G: 0.36; B: 0.42);
var
  GroundY: Double;
begin
  for var i := 0 to DustCount - 1 do
  begin
    var Dice: TXorShift := DiceOf(i * 13 + 700);
    var Off: Double := Between(Dice, -DustReach, DustReach);
    var Age: Double := FSince - 0.2 - Abs(Off) / 620;
    var Share: Double := Age / Between(Dice, 0.8, 1.9);
    if (Share <= 0) or (Share >= 1) then
      Continue;
    if not FScene.TryGroundAt(FX + Off, GroundY) then
      Continue;
    var Driven: Double := Sign(Off) * Between(Dice, 26, 96) * 0.8 * (1 - Exp(-2.4 * Age));
    var Side: Double := Between(Dice, 16, 42) * (1 + Share * 1.4);
    FStrokes.Picture(FSmoke[i mod PuffShapes], False, FX + Off + Driven,
      GroundY - 5 - Share * 13 * Dice.NextUnit, Side, Side * 0.6,
      Between(Dice, 0, 6), DustInk, 0.38 * (1 - Share) * Bounded(Share * 8));
  end;
end;

procedure TDiscBlast.DrawWave;
const
  WaveSteps = 90;
  WaveSeconds = 1.25;
var
  Crest, Wake: TStrokePath;
begin
  var Light: Double := Power(1 - Bounded(FSince / WaveSeconds), 1.5);
  if Light <= 0 then
    Exit;
  var Reach: Double := WaveStart + WaveRange * (1 - Exp(-WaveHaste * FSince));
  SetLength(Crest, WaveSteps + 1);
  SetLength(Wake, WaveSteps + 1);
  for var i := 0 to WaveSteps do
  begin
    var Angle: Double := i / WaveSteps * FullTurn;
    var Torn: Double := 0.65 + 0.35 * Sin(Angle * 9 + Chance(i, 1, 1) * 3);
    var Outer: TFlatPoint := Flattened(FX, FY, OnRing(Reach, Angle, LockedPose));
    var Inner: TFlatPoint := Flattened(FX, FY, OnRing(Reach * 0.94, Angle, LockedPose));
    Crest[i] := StrokePoint(Outer.X, Outer.Y, Torn);
    Wake[i] := StrokePoint(Inner.X, Inner.Y, Torn);
  end;
  FStrokes.Line(Wake, 26, PlasmaBlue, Light * 0.6);
  FStrokes.Line(Crest, 8, PlasmaBlue, Light);
  FStrokes.Line(Crest, 2.2, PureWhite, Light);
end;

procedure TDiscBlast.DrawSparks;
const
  Tail = 0.03; // seconds
  Drag = 2;
  Pull = 70;
var
  GroundY: Double;
begin
  for var i := 0 to SparkCount - 1 do
  begin
    var Age: Double := FSince - FSparks[i].Start;
    var Share: Double := Age / FSparks[i].Life;
    if (Share < 0) or (Share > 1) then
      Continue;
    var Was: Double := Max(0.0, Age - Tail);
    var Way: Double := (1 - Exp(-Drag * Age)) / Drag;
    var WayWas: Double := (1 - Exp(-Drag * Was)) / Drag;
    var X: Double := FX + FSparks[i].SpeedX * Way;
    var Y: Double := FY + FSparks[i].SpeedY * Way + Pull * Sqr(Age);
    if FScene.TryGroundAt(X, GroundY) and (Y > GroundY) then
      Continue;
    FStrokes.Streak(FX + FSparks[i].SpeedX * WayWas,
      FY + FSparks[i].SpeedY * WayWas + Pull * Sqr(Was), X, Y, FSparks[i].Width,
      PureWhite.Toward(FSparks[i].Ink, Bounded(Share * 3)), 1 - Sqr(Share));
  end;
end;

procedure TDiscBlast.Draw(ANow: Double);
begin
  FNow := ANow;
  FSince := ANow - BurstAt;
  FX := FScene.Heart.X;
  FY := FScene.Heart.Y;
  if FSince < 0 then
  begin
    DrawPoint;
    Exit;
  end;
  DrawForks;
  DrawRays;
  DrawBeams;
  DrawFire;
  DrawStormInside;
  DrawPlateBlasts;
  DrawDust;
  DrawWave;
  DrawSparks;
end;

procedure TDiscBlast.DrawAfterglow(ANow: Double);
const
  GlowSeconds = 0.12;
  Beyond = 99; // the frame may be shaken aside
begin
  var Since: Double := ANow - BurstAt - BlowFrameSeconds;
  if (Since < 0) or (Since >= GlowSeconds) then
    Exit;
  FStrokes.Fill(-Beyond, -Beyond, FrameWidth + Beyond, FrameHeight + Beyond,
    PlasmaWhite, 0.95 * (1 - Since / GlowSeconds));
end;

end.
