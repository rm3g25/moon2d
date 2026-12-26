{
  Tests.DiscRage.Scene - the shell of TEK-R1 coming off and gathered back:
  each moment is told once and in its order; the rim whirls up
  to the break; every plate starts from its
  place in the rim, flies clear of the eye, and is home before the blaze;
  none of them ever leaps; and once home it goes where the robot goes.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.DiscRage.Scene;

interface

uses
  DUnitX.TestFramework,
  Sdl2.Core, DiscRage.Scene;

type
  [TestFixture]
  TDiscRageTests = class
  private
    FScene: TDiscRage;
    FSeat: TShellSeat;
    procedure TickTo(ASeconds: Double);
    function FromHeart(AIndex: Integer): Double;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestIdleItIsNeitherBareNorRaging;
    [Test]
    procedure TestEachMomentIsToldOnceAndInOrder;
    [Test]
    procedure TestTheRimStandsThenWhirlsUpTillItBreaks;
    [Test]
    procedure TestTheShellIsOffFromTheBreakToTheBlaze;
    [Test]
    procedure TestThePlatesPartFromTheirPlacesInTheRim;
    [Test]
    procedure TestThePlatesFlyClearOfTheEye;
    [Test]
    procedure TestEveryPlateIsHomeBeforeTheBlaze;
    [Test]
    procedure TestNoPlateLeaps;
    [Test]
    procedure TestAPlateAtHomeGoesWithTheRobot;
    [Test]
    procedure TestAClearEndsItAtOnce;
  end;

implementation

uses
  System.SysUtils, System.Math;

const
  HeartX = 250.0;
  HeartY = 120.0;
  RimAngle = 0.7;
  TickSeconds = 1 / 33;
  AnyDice = 77;

procedure TDiscRageTests.Setup;
var
  Heart: TSdlFPoint;
begin
  Heart.X := HeartX;
  Heart.Y := HeartY;
  FSeat.X := HeartX;
  FSeat.Y := HeartY;
  FSeat.Angle := RimAngle;
  FScene := TDiscRage.Create;
  FScene.Start(Heart, AnyDice);
end;

procedure TDiscRageTests.TearDown;
begin
  FreeAndNil(FScene);
end;

procedure TDiscRageTests.TickTo(ASeconds: Double);
begin
  while FScene.Seconds(0) < ASeconds do
    FScene.Tick(RimAngle);
end;

function TDiscRageTests.FromHeart(AIndex: Integer): Double;
begin
  var Pose: TPlatePose := FScene.PlateAt(AIndex, FSeat, 0);
  Result := Hypot(Pose.X - FSeat.X, Pose.Y - FSeat.Y);
end;

procedure TDiscRageTests.TestIdleItIsNeitherBareNorRaging;
begin
  FScene.Clear;
  FScene.Tick(RimAngle);

  Assert.IsFalse(FScene.Running, 'it runs');
  Assert.IsFalse(FScene.Bare, 'it is bare');
  Assert.IsFalse(FScene.Raging, 'it rages');
  Assert.IsTrue(FScene.PlatesSeated = 0, 'plates sit');
end;

procedure TDiscRageTests.TestEachMomentIsToldOnceAndInOrder;
begin
  var Told: string := '';
  while FScene.Seconds(0) < BlazeAt + 2 do
  begin
    FScene.Tick(RimAngle);
    if FScene.Breaks then
      Told := Told + 'b';
    if FScene.Wakes then
      Told := Told + 'w';
    for var i := 1 to FScene.Seated do
      Told := Told + 's';
    if FScene.Blazes then
      Told := Told + 'B';
  end;

  Assert.IsTrue(Told = 'bwssssssB', 'told: ' + Told);
end;

procedure TDiscRageTests.TestTheRimStandsThenWhirlsUpTillItBreaks;
begin
  TickTo(WhirlAt - TickSeconds);
  Assert.IsTrue(FScene.SpinScale = 0, 'it turns before the whirl');
  var Last: Double := 0;
  while FScene.Seconds(1) < BreakAt do
  begin
    FScene.Tick(RimAngle);
    Assert.IsTrue(FScene.SpinScale >= Last, 'it slows');
    Last := FScene.SpinScale;
  end;
  Assert.IsTrue(Last > 5, 'it never gets up to speed');
  TickTo(BreakAt);
  Assert.IsTrue(FScene.SpinScale = 0, 'the bare hub whirls on');
end;

procedure TDiscRageTests.TestTheShellIsOffFromTheBreakToTheBlaze;
begin
  TickTo(BreakAt - TickSeconds * 2);
  Assert.IsFalse(FScene.Bare, 'before the break');
  TickTo(BreakAt);
  Assert.IsTrue(FScene.Bare, 'at the break');
  TickTo(BlazeAt - TickSeconds * 2);
  Assert.IsTrue(FScene.Bare, 'before the blaze');
  Assert.IsFalse(FScene.Raging, 'it rages too soon');
  TickTo(BlazeAt);
  Assert.IsFalse(FScene.Bare, 'at the blaze');
  Assert.IsTrue(FScene.Raging, 'it does not rage');
end;

procedure TDiscRageTests.TestThePlatesPartFromTheirPlacesInTheRim;
begin
  TickTo(BreakAt);

  // The tick may come a whole one after the break itself
  for var i := 0 to ShellPlates - 1 do
    Assert.IsTrue(InRange(FromHeart(i), 11, 21),
      Format('plate %d is %.1f from the eye', [i, FromHeart(i)]));
end;

procedure TDiscRageTests.TestThePlatesFlyClearOfTheEye;
begin
  TickTo(FirstCatchAt - TickSeconds);

  for var i := 0 to ShellPlates - 1 do
    Assert.IsTrue(FromHeart(i) > 30,
      Format('plate %d is %.1f from the eye', [i, FromHeart(i)]));
end;

procedure TDiscRageTests.TestEveryPlateIsHomeBeforeTheBlaze;
begin
  TickTo(BlazeAt - TickSeconds);

  Assert.IsTrue(FScene.PlatesSeated = ShellPlates, 'a plate is not home');
  for var i := 0 to ShellPlates - 1 do
    Assert.IsTrue(InRange(FromHeart(i), 12.9, 13.1),
      Format('plate %d is %.1f from the eye', [i, FromHeart(i)]));
end;

procedure TDiscRageTests.TestNoPlateLeaps;
const
  FramesATick = 10;
  // The fastest is on its way home, and the lightning shakes it
  FarthestAFrame = 7;
var
  Were: array [0..ShellPlates - 1] of TPlatePose;
begin
  TickTo(BreakAt);
  for var i := 0 to ShellPlates - 1 do
    Were[i] := FScene.PlateAt(i, FSeat, 0);
  while FScene.Seconds(0) < BlazeAt do
  begin
    for var j := 1 to FramesATick do
      for var i := 0 to ShellPlates - 1 do
      begin
        var Pose: TPlatePose := FScene.PlateAt(i, FSeat, j / FramesATick);
        var Way: Double := Hypot(Pose.X - Were[i].X, Pose.Y - Were[i].Y);
        Assert.IsTrue(Way < FarthestAFrame,
          Format('plate %d leapt %.1f at %.2f', [i, Way, FScene.Seconds(0)]));
        Were[i] := Pose;
      end;
    FScene.Tick(RimAngle);
  end;
end;

procedure TDiscRageTests.TestAPlateAtHomeGoesWithTheRobot;
const
  AwayX = 90;
  AwayY = -30;
begin
  TickTo(BlazeAt + 1);
  var Here: TPlatePose := FScene.PlateAt(2, FSeat, 0);
  FSeat.X := FSeat.X + AwayX;
  FSeat.Y := FSeat.Y + AwayY;
  var There: TPlatePose := FScene.PlateAt(2, FSeat, 0);

  Assert.IsTrue(SameValue(There.X - Here.X, AwayX, 0.001), 'across');
  Assert.IsTrue(SameValue(There.Y - Here.Y, AwayY, 0.001), 'up');
end;

procedure TDiscRageTests.TestAClearEndsItAtOnce;
begin
  TickTo(FirstCatchAt);
  FScene.Clear;

  Assert.IsFalse(FScene.Running, 'it runs');
  Assert.IsFalse(FScene.Bare, 'it is bare');
end;

initialization
  TDUnitX.RegisterTestFixture(TDiscRageTests);

end.
