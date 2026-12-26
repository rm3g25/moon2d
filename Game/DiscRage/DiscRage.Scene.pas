{
  DiscRage.Scene - TEK-R1 shot to its last life the first time, as it goes:
  its rim stops, then whirls up till it is one red blur and flies apart in
  six plates, and the bare eye hangs dark. Then the eye lights, finds the hero and takes the plates
  back with lightning, one by one, and each that sits lights a cell of the
  second row of lives. With the sixth it blazes up and fights on, red-hot.

  A clock and the ways of the plates. It draws nothing (DiscRage.Painter)
  and changes nothing in the robot: what is due on a tick is told, and the
  game acts on it. Once the shell is whole it goes on telling where the
  plates sit, till the robot is dead: they have never sat even since.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscRage.Scene;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core;

const
  ShellPlates = 6;

  // The scene's moments, seconds since the last shot
  WhirlAt = 0.5;
  BreakAt = 1.4;
  WakeAt = 2.1;
  FirstCatchAt = 2.5;
  CatchEvery = 0.17;
  // From the lightning's touch to the plate in its seat
  FlySeconds = 0.34;
  BlazeAt = 3.85;

type
  // Where the robot is and how its rim stands
  TShellSeat = record
    X, Y: Double;
    Angle: Double; // radians clockwise
  end;

  TPlatePose = record
    X, Y: Double; // the middle of the plate
    Turn: Double; // of the plate about the eye's axis, from the art's place
    Tilt: Double; // out of the frame, radians
    Heat: Double; // 0..1 and past it when white
    Caught: Boolean; // the lightning has it, and it is not in its seat
    SinceSeated: Double; // seconds, below 0 before
  end;

  TDiscRage = class
  private type
    TFlight = record
      Speed: Double; // units a second
      TurnRate, TiltRate: Double;
    end;
  private
    FRunning: Boolean;
    FTicks: Integer;
    FHeart: TSdlFPoint;
    FAngle: Double; // of the rim as it broke
    FFlights: array [0..ShellPlates - 1] of TFlight;
    FBreaks, FWakes, FBlazes: Boolean;
    FSeated: Integer; // on this tick
    function Crossed(AMoment: Double): Boolean;
  public
    // The robot stands still from here to the blaze
    procedure Start(const AHeart: TSdlFPoint; ASeed: Cardinal);
    procedure Clear;
    // Once per logic tick; AAngle - of the rim, radians clockwise
    procedure Tick(AAngle: Double);
    function Seconds(AAlpha: Single): Double;
    // How fast the rim is to go till the blaze, 1 - as it flew at first
    function SpinScale: Double;
    // The whirl's strength, 0..1; nothing once the shell is off
    function WhirlOf(AAlpha: Single): Double;
    function PlateAt(AIndex: Integer; const ASeat: TShellSeat;
      AAlpha: Single): TPlatePose;
    // How many plates sit
    function PlatesSeated: Integer;
    property Running: Boolean read FRunning;
    property Heart: TSdlFPoint read FHeart;
    // The shell is off, or not yet back whole
    function Bare: Boolean;
    // Red-hot and fighting
    function Raging: Boolean;
    // On this tick only
    property Breaks: Boolean read FBreaks;
    property Wakes: Boolean read FWakes;
    property Blazes: Boolean read FBlazes;
    property Seated: Integer read FSeated;
  end;

// When the lightning takes the plate, and when it sits
function CatchAt(AIndex: Integer): Double;
function SeatAt(AIndex: Integer): Double;

implementation

uses
  System.Math, Render.Brush, DiscDeath.Space;

const
  SceneTicksPerSecond = 33; // tickRate of Game.Config

  // Across and about, as an eye would look for them
  CatchOrder: array [0..ShellPlates - 1] of Integer = (0, 3, 1, 5, 2, 4);

  // The middle of a plate from the axis in the art, and in the rage: they
  // sit so far out, the heat shows between them
  PlateMiddle = 11.5;
  SeatMiddle = 13.0;
  FastestSpin = 7;
  // Thrown off, slowed by the air, and sinking
  AirDrag = 2.6;
  // The way they go winds after the rim, radians
  Winding = 0.55;
  Flat = 0.75; // down the frame they go less far than across
  Sinking = 16;
  // The lightning holds a plate this long before it pulls
  HoldSeconds = 0.11;
  Tremble = 0.9;

  RageHeat = 0.42;

function CatchAt(AIndex: Integer): Double;
begin
  Result := FirstCatchAt + CatchOrder[AIndex] * CatchEvery;
end;

function SeatAt(AIndex: Integer): Double;
begin
  Result := CatchAt(AIndex) + FlySeconds;
end;

procedure TDiscRage.Start(const AHeart: TSdlFPoint; ASeed: Cardinal);
begin
  FRunning := True;
  FTicks := 0;
  FHeart := AHeart;
  FAngle := 0;
  FBreaks := False;
  FWakes := False;
  FBlazes := False;
  FSeated := 0;
  var Dice: TXorShift;
  Dice.Seed := ASeed or 1;
  for var i := 0 to ShellPlates - 1 do
  begin
    FFlights[i].Speed := Between(Dice, 180, 275);
    FFlights[i].TurnRate := Between(Dice, -4.5, -1.5);
    FFlights[i].TiltRate := Between(Dice, -4, 4);
  end;
end;

procedure TDiscRage.Clear;
begin
  FRunning := False;
  FBreaks := False;
  FWakes := False;
  FBlazes := False;
  FSeated := 0;
end;

function TDiscRage.Seconds(AAlpha: Single): Double;
begin
  Result := (FTicks + AAlpha) / SceneTicksPerSecond;
end;

function TDiscRage.Crossed(AMoment: Double): Boolean;
begin
  Result := (Seconds(-1) < AMoment) and (Seconds(0) >= AMoment);
end;

procedure TDiscRage.Tick(AAngle: Double);
begin
  if not FRunning then
    Exit;
  Inc(FTicks);
  FBreaks := Crossed(BreakAt);
  if FBreaks then
    FAngle := AAngle;
  FWakes := Crossed(WakeAt);
  FBlazes := Crossed(BlazeAt);
  FSeated := 0;
  for var i := 0 to ShellPlates - 1 do
    FSeated := FSeated + Ord(Crossed(SeatAt(i)));
end;

function TDiscRage.PlatesSeated: Integer;
begin
  Result := 0;
  for var i := 0 to ShellPlates - 1 do
    Result := Result + Ord(FRunning and (Seconds(0) >= SeatAt(i)));
end;

function TDiscRage.Bare: Boolean;
begin
  Result := FRunning and (Seconds(0) >= BreakAt) and (Seconds(0) < BlazeAt);
end;

function TDiscRage.Raging: Boolean;
begin
  Result := FRunning and (Seconds(0) >= BlazeAt);
end;

function TDiscRage.WhirlOf(AAlpha: Single): Double;
begin
  var Now: Double := Seconds(AAlpha);
  Result := 0;
  if FRunning and (Now < BreakAt) then
    Result := Bounded((Now - WhirlAt) / (BreakAt - WhirlAt));
end;

function TDiscRage.SpinScale: Double;
begin
  Result := FastestSpin * Sqr(WhirlOf(0));
end;

// Free till the lightning takes it; then from where it was caught into its
// seat, faster and faster
function TDiscRage.PlateAt(AIndex: Integer; const ASeat: TShellSeat;
  AAlpha: Single): TPlatePose;
begin
  var Now: Double := Seconds(AAlpha);
  var Taken: Double := CatchAt(AIndex);
  var Middle: Double := (AIndex + 0.5) / ShellPlates * FullTurn;
  Result.SinceSeated := Now - SeatAt(AIndex);
  Result.Caught := (Now > Taken) and (Result.SinceSeated < 0);

  var Free: Double := Max(0.0, Min(Now, Taken) - BreakAt);
  var Way: Double := PlateMiddle +
    FFlights[AIndex].Speed * (1 - Exp(-AirDrag * Free)) / AirDrag;
  var Heading: Double := Middle + FAngle - Winding * (1 - Exp(-AirDrag * Free));
  var FreeX: Double := FHeart.X + Cos(Heading) * Way;
  var FreeY: Double := FHeart.Y + Sin(Heading) *
    (PlateMiddle + (Way - PlateMiddle) * Flat) + Sinking * Sqr(Free);
  if Result.Caught then
  begin
    FreeX := FreeX + Sin(Now * 130 + AIndex) * Tremble;
    FreeY := FreeY + Sin(Now * 117 + AIndex * 2) * Tremble;
  end;

  var Pulled: Double := Bounded((Now - Taken - HoldSeconds) / (FlySeconds - HoldSeconds));
  Pulled := Pulled * Pulled * Pulled;
  Result.X := Mixed(FreeX, ASeat.X + Cos(Middle + ASeat.Angle) * SeatMiddle, Pulled);
  Result.Y := Mixed(FreeY, ASeat.Y + Sin(Middle + ASeat.Angle) * SeatMiddle, Pulled);
  Result.Turn := Mixed(FAngle + FFlights[AIndex].TurnRate * Free, ASeat.Angle, Pulled);
  Result.Tilt := FFlights[AIndex].TiltRate * Free * (1 - Pulled);

  Result.Heat := 0.9 * Exp(-2.5 * Max(0.0, Now - BreakAt));
  if Result.Caught then
    Result.Heat := Max(Result.Heat, 0.8 * Risen(Now, Taken, SeatAt(AIndex)));
  if Result.SinceSeated >= 0 then
    Result.Heat := RageHeat + 0.9 * Exp(-4 * Result.SinceSeated);
end;

end.
