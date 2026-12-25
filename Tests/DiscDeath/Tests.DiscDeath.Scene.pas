{
  Tests.DiscDeath.Scene - the death of TEK-R1 as a clock and a body: the
  rings stand at every moment as on the stand (tools/disc-death); the rim
  runs away the way opposite to its own; the upheaval started when it is
  due strikes on the scene's own tick; the world is held and the hero is
  spared as long as told and no longer; the vortex takes a bullet that
  comes near and none from afar; the eye lands on what is there, stops
  short of the hero, looks at him and goes out, and over a pit is gone.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.DiscDeath.Scene;

interface

uses
  DUnitX.TestFramework,
  Sdl2.Core, DiscDeath.Scene;

type
  [TestFixture]
  TDiscSceneTests = class
  private
    FScene: TDiscScene;
    FFloorFrom, FFloorTill: Single; // solid from FFloorTop down between them
    FFloorTop: Single;
    FFloorWay: TSdlFPoint; // this tick
    FFloorSway: Single;
    function FloorCarry(AX, AFeetY: Single): TSdlFPoint;
    function FloorSwayAt(AX, AFeetY, AAlpha: Single): Single;
    procedure MoveFloor(AX, AY: Single);
    function Solid(AX, AY: Single): Boolean;
    procedure StartAt(ARate: Double);
    procedure TickTo(ASeconds: Double);
    procedure CheckStand(const AMoment, AName: string; AGot, AWanted,
      ASlack: Double);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestIdleItHoldsNothing;
    [Test]
    procedure TestARingStandsInDepthAsOnTheStand;
    [Test]
    procedure TestTheDiscGoesThroughItsMomentsAsOnTheStand;
    [Test]
    procedure TestTheRimRunsAwayAgainstItsOwnTurn;
    [Test]
    procedure TestTheUpheavalStrikesOnTheScenesTick;
    [Test]
    procedure TestTheWorldIsHeldAndTheHeroSpared;
    [Test]
    procedure TestDeadIronFirstThenThePull;
    [Test]
    procedure TestTheVortexTakesABulletShotPastIt;
    [Test]
    procedure TestABulletFarOffKeepsItsWay;
    [Test]
    procedure TestNothingIsPulledInTheDark;
    [Test]
    procedure TestTheGroundIsWhatIsUnderTheBlast;
    [Test]
    procedure TestTheEyeComesToTheHeroAndLooksAtHim;
    [Test]
    procedure TestTheEyeOpensOnceAndGoesOut;
    [Test]
    procedure TestTheEyeRidesWhatItLiesOn;
    [Test]
    procedure TestTheEyeIsDrawnWithTheBobOfWhatItLiesOn;
    [Test]
    procedure TestTheEyeFallsWhenItIsLeftWithNothing;
    [Test]
    procedure TestOverAPitTheEyeIsGone;
    [Test]
    procedure TestAClearEndsItAtOnce;
  end;

implementation

uses
  System.SysUtils, Effects.Footing, Game.Upheaval, DiscDeath.Space;

const
  TicksPerSecond = 33;
  // The stand turns the rim so fast at the last shot, radians a second
  StandRate = 5.2;
  FloorY = 352;
  HeroX = 98;
  HeroY = 336;
  Settled = 12.0; // the second when all of it is long over

type
  TStandMoment = record
    Now: Double;
    Turned: Double; // since the last shot
    Rate, Charge, Smear, Heat, Size, Field: Double;
    OuterTilt, OuterHead, InnerTilt, InnerHead: Double;
  end;

function PointOf(AX, AY: Single): TSdlFPoint;
begin
  Result.X := AX;
  Result.Y := AY;
end;

procedure TDiscSceneTests.Setup;
var
  Footing: TFooting;
begin
  FFloorTop := FloorY;
  FFloorWay := PointOf(0, 0);
  FFloorSway := 0;
  Footing.Carry := FloorCarry;
  Footing.Sway := FloorSwayAt;
  FFloorFrom := 0;
  FFloorTill := 512;
  FScene := TDiscScene.Create(Solid, Footing);
end;

procedure TDiscSceneTests.TearDown;
begin
  FScene.Free;
end;

function TDiscSceneTests.Solid(AX, AY: Single): Boolean;
begin
  Result := (AY >= FFloorTop) and (AX >= FFloorFrom) and (AX < FFloorTill);
end;

// The floor as a pad: it carries what stood on it a tick ago
function TDiscSceneTests.FloorCarry(AX, AFeetY: Single): TSdlFPoint;
const
  StandSlack = 0.5;
begin
  Result := PointOf(0, 0);
  if Abs(FFloorTop - FFloorWay.Y - AFeetY) < StandSlack then
    Result := FFloorWay;
end;

function TDiscSceneTests.FloorSwayAt(AX, AFeetY, AAlpha: Single): Single;
begin
  Result := FFloorSway;
end;

procedure TDiscSceneTests.MoveFloor(AX, AY: Single);
begin
  FFloorWay := PointOf(AX, AY);
  FFloorTop := FFloorTop + AY;
end;

procedure TDiscSceneTests.StartAt(ARate: Double);
begin
  FScene.Start(PointOf(248, 120), 0, ARate / TicksPerSecond);
end;

procedure TDiscSceneTests.TickTo(ASeconds: Double);
begin
  while FScene.Seconds(1) <= ASeconds do
    FScene.Tick(PointOf(HeroX, HeroY));
end;

procedure TDiscSceneTests.CheckStand(const AMoment, AName: string; AGot,
  AWanted, ASlack: Double);
begin
  Assert.IsTrue(Abs(AGot - AWanted) <= ASlack, Format('%s: %s is %.4f, on the stand %.4f',
    [AMoment, AName, AGot, AWanted]));
end;

procedure TDiscSceneTests.TestIdleItHoldsNothing;
begin
  FScene.Tick(PointOf(HeroX, HeroY));
  Assert.IsFalse(FScene.HoldsWorld, 'The world goes on');
  Assert.IsFalse(FScene.Spares, 'The hero can be wounded');
  Assert.IsFalse(FScene.Pulls, 'The bullets fly straight');
  Assert.IsFalse(FScene.EyeAt(0).Shown, 'No eye');
  Assert.IsTrue(FScene.LightAt(0) = 0, 'No light');
end;

procedure TDiscSceneTests.TestARingStandsInDepthAsOnTheStand;
const
  Slack = 1E-4;
var
  Pose: TRingPose;
begin
  Pose.Tilt := 0.9;
  Pose.Head := -0.4;
  var Point: TSpacePoint := OnRing(10, 0.7, Pose, 2);
  CheckStand('ring', 'X', Point.X, 7.99401, Slack);
  CheckStand('ring', 'Y', Point.Y, -0.73301, Slack);
  CheckStand('ring', 'Z', Point.Z, 6.28955, Slack);

  var Flat: TFlatPoint := Flattened(100, 50, Point);
  CheckStand('frame', 'X', Flat.X, 107.78123, Slack);
  CheckStand('frame', 'Y', Flat.Y, 49.28650, Slack);
  CheckStand('frame', 'scale', Flat.Scale, 0.97338, Slack);
end;

procedure TDiscSceneTests.TestTheDiscGoesThroughItsMomentsAsOnTheStand;
const
  // The stand sums the turn in steps of 1/240 of a second
  TurnSlack = 0.2;
  Slack = 0.002;
  Moments: array [0..4] of TStandMoment = (
    (Now: 1.0; Turned: 1.472; Rate: 1.882; Charge: 0; Smear: 0; Heat: 0; Size: 1;
      Field: 0; OuterTilt: 0; OuterHead: 0; InnerTilt: 0; InnerHead: 0),
    (Now: 2.5; Turned: 0.897; Rate: -3.789; Charge: 0.0872; Smear: 0.0197;
      Heat: 0.0057; Size: 1; Field: 0; OuterTilt: 0; OuterHead: 0; InnerTilt: 0;
      InnerHead: 0),
    (Now: 3.4; Turned: -16.225; Rate: -44.261; Charge: 0.5136; Smear: 1;
      Heat: 0.1979; Size: 1; Field: 24.429; OuterTilt: 0.9792; OuterHead: 1.2622;
      InnerTilt: -0.7651; InnerHead: -1.7013),
    (Now: 4.5; Turned: -91.744; Rate: -72.8; Charge: 0.9767; Smear: 1;
      Heat: 0.8737; Size: 1; Field: 83.080; OuterTilt: 1.0571; OuterHead: 4.7675;
      InnerTilt: -0.5488; InnerHead: -5.8531),
    (Now: 5.3; Turned: -149.984; Rate: -72.8; Charge: 1; Smear: 1; Heat: 1.25;
      Size: 0.7256; Field: 51.202; OuterTilt: 1.33; OuterHead: 6.1232;
      InnerTilt: 1.33; InnerHead: -6.4432));
begin
  StartAt(StandRate);
  for var i := 0 to High(Moments) do
  begin
    TickTo(Moments[i].Now);
    var Past: Double := (Moments[i].Now - FScene.Seconds(0)) * TicksPerSecond;
    var State: TDiscState := FScene.StateAt(Past);
    var Moment: string := Format('%.1f s', [Moments[i].Now]);
    CheckStand(Moment, 'the turn', State.Spin, Moments[i].Turned, TurnSlack);
    CheckStand(Moment, 'the rate', State.Rate, Moments[i].Rate, Slack);
    CheckStand(Moment, 'the charge', State.Charge, Moments[i].Charge, Slack);
    CheckStand(Moment, 'the smear', State.Smear, Moments[i].Smear, Slack);
    CheckStand(Moment, 'the heat', State.Heat, Moments[i].Heat, Slack);
    CheckStand(Moment, 'the size', State.Size, Moments[i].Size, Slack);
    CheckStand(Moment, 'the field', State.Field, Moments[i].Field, 0.02);
    CheckStand(Moment, 'the outer tilt', State.Outer.Tilt, Moments[i].OuterTilt, Slack);
    CheckStand(Moment, 'the outer head', State.Outer.Head, Moments[i].OuterHead, Slack);
    CheckStand(Moment, 'the inner tilt', State.Inner.Tilt, Moments[i].InnerTilt, Slack);
    CheckStand(Moment, 'the inner head', State.Inner.Head, Moments[i].InnerHead, Slack);
  end;
end;

procedure TDiscSceneTests.TestTheRimRunsAwayAgainstItsOwnTurn;
begin
  StartAt(StandRate);
  TickTo(LockAt);
  Assert.IsTrue(FScene.StateAt(0).Rate < 0, 'It spun clockwise: it runs back');
  StartAt(-StandRate);
  TickTo(LockAt);
  Assert.IsTrue(FScene.StateAt(0).Rate > 0, 'It spun the other way: it runs clockwise');
end;

// The game ticks the upheaval first and starts it after the scene's tick
procedure TDiscSceneTests.TestTheUpheavalStrikesOnTheScenesTick;
begin
  var Upheaval: TUpheaval := TUpheaval.Create;
  try
    StartAt(StandRate);
    var Dues: Integer := 0;
    var Blows: Integer := 0;
    while FScene.Seconds(0) < Settled do
    begin
      Upheaval.Tick;
      FScene.Tick(PointOf(HeroX, HeroY));
      if FScene.BendDue then
      begin
        Upheaval.Start(FScene.Heart, FScene.PlanLeft);
        Inc(Dues);
      end;
      Assert.IsTrue(Upheaval.Struck = FScene.Blew, 'The two blows fall on one tick');
      Blows := Blows + Ord(FScene.Blew);
    end;
    Assert.IsTrue(Dues = 1, 'Due once');
    Assert.IsTrue(Blows = 1, 'One blow');
  finally
    Upheaval.Free;
  end;
end;

procedure TDiscSceneTests.TestTheWorldIsHeldAndTheHeroSpared;
begin
  StartAt(StandRate);
  Assert.IsTrue(FScene.HoldsWorld and FScene.Spares, 'From the last shot on');
  TickTo(BurstAt);
  Assert.IsTrue(FScene.HoldsWorld and FScene.Spares, 'Up to the blow');
  TickTo(BurstAt + 1);
  Assert.IsFalse(FScene.HoldsWorld, 'A second later the world goes on');
  Assert.IsTrue(FScene.Spares, 'And the hero has a moment yet');
  TickTo(BurstAt + 3);
  Assert.IsFalse(FScene.Spares, 'Then he is on his own');
end;

procedure TDiscSceneTests.TestDeadIronFirstThenThePull;
begin
  StartAt(StandRate);
  Assert.IsTrue(FScene.Lifeless and not FScene.Pulls, 'Dead iron');
  TickTo(VortexAt);
  Assert.IsTrue(FScene.Pulls and not FScene.Lifeless, 'It pulls');
end;

procedure TDiscSceneTests.TestTheVortexTakesABulletShotPastIt;
const
  Patience = 2 * TicksPerSecond;
begin
  StartAt(StandRate);
  TickTo(VortexAt);
  // From the hero up and to the left of the disc: it would miss by far
  var X: Double := HeroX;
  var Y: Double := HeroY;
  var WayX: Double := 3;
  var WayY: Double := -14;
  var Taken: Boolean := False;
  for var i := 1 to Patience do
  begin
    Taken := FScene.Swallows(X, Y, WayX, WayY);
    if Taken then
      Break;
    X := X + WayX;
    Y := Y + WayY;
  end;
  Assert.IsTrue(Taken, 'It ends in the vortex');
end;

procedure TDiscSceneTests.TestABulletFarOffKeepsItsWay;
begin
  StartAt(StandRate);
  TickTo(LockAt);
  var WayX: Double := 9;
  var WayY: Double := 1;
  Assert.IsFalse(FScene.Swallows(500, 380, WayX, WayY), 'Not taken');
  Assert.IsTrue((WayX = 9) and (WayY = 1), 'Not turned');
end;

procedure TDiscSceneTests.TestNothingIsPulledInTheDark;
begin
  StartAt(StandRate);
  TickTo((DarkAt + BurstAt) / 2);
  var WayX: Double := 9;
  var WayY: Double := 1;
  Assert.IsFalse(FScene.Swallows(248, 122, WayX, WayY), 'Not taken at its very heart');
  Assert.IsTrue(WayX = 9, 'Not turned');
end;

procedure TDiscSceneTests.TestTheGroundIsWhatIsUnderTheBlast;
var
  Ground: Double;
begin
  FFloorTill := 300;
  StartAt(StandRate);
  TickTo(BurstAt + 0.1);
  Assert.IsTrue(FScene.TryGroundAt(248, Ground), 'A floor');
  Assert.IsTrue(Abs(Ground - FloorY) <= 2, 'Where it is');
  Assert.IsFalse(FScene.TryGroundAt(400, Ground), 'A pit');
  Assert.IsFalse(FScene.TryGroundAt(-20, Ground), 'Past the screen');
end;

procedure TDiscSceneTests.TestTheEyeComesToTheHeroAndLooksAtHim;
const
  AtHisFeet = 60; // units
begin
  StartAt(StandRate);
  var Landed: Integer := 0;
  var Opened: Double := 0;
  while FScene.Seconds(0) < Settled do
  begin
    FScene.Tick(PointOf(HeroX, HeroY));
    Landed := Landed + Ord(FScene.EyeLands);
    if FScene.EyeOpens then
      Opened := FScene.Seconds(0);
    if (Opened > 0) and (FScene.Seconds(0) < Opened + 0.3) and
      (FScene.Seconds(0) > Opened + 0.2) then
      Assert.IsTrue((FScene.EyeAt(0).Awake = 1) and (FScene.EyeAt(0).LookX < 0),
        'Open, and on him');
  end;
  var Eye: TEyeState := FScene.EyeAt(0);
  Assert.IsTrue(Landed >= 2, 'It hops');
  Assert.IsTrue(Opened >= BurstAt + 2.5, 'It takes its time');
  Assert.IsTrue(Abs(Eye.Y - (FloorY - HubRadius)) < 1, 'It lies on the floor');
  Assert.IsTrue((Eye.X > HeroX) and (Eye.X < HeroX + AtHisFeet), 'At his feet, short of him');
end;

procedure TDiscSceneTests.TestTheEyeOpensOnceAndGoesOut;
begin
  StartAt(StandRate);
  var Opens: Integer := 0;
  while FScene.Seconds(0) < Settled do
  begin
    FScene.Tick(PointOf(HeroX, HeroY));
    Opens := Opens + Ord(FScene.EyeOpens);
  end;
  Assert.IsTrue(Opens = 1, 'Once');
  Assert.IsTrue(FScene.EyeAt(0).Shown, 'The iron stays');
  Assert.IsTrue(FScene.EyeAt(0).Glow = 0, 'The light does not');
end;

procedure TDiscSceneTests.TestTheEyeRidesWhatItLiesOn;
const
  WayX = 1.5;
  WayY = -2.25;
  Ticks = 20;
begin
  StartAt(StandRate);
  TickTo(Settled);
  var Before: TEyeState := FScene.EyeAt(1);
  for var i := 1 to Ticks do
  begin
    MoveFloor(WayX, WayY);
    FScene.Tick(PointOf(HeroX, HeroY));
  end;
  var After: TEyeState := FScene.EyeAt(1);
  Assert.IsTrue(Abs(After.X - Before.X - WayX * Ticks) < 0.01, 'Across with it');
  Assert.IsTrue(Abs(After.Y - Before.Y - WayY * Ticks) < 0.01, 'And up with it');
end;

procedure TDiscSceneTests.TestTheEyeIsDrawnWithTheBobOfWhatItLiesOn;
begin
  StartAt(StandRate);
  TickTo(Settled);
  var Level: Double := FScene.EyeAt(0.5).Y;
  FFloorSway := 1.25;
  Assert.IsTrue(Abs(FScene.EyeAt(0.5).Y - Level - 1.25) < 0.001, 'As far down as the deck');
  FScene.Tick(PointOf(HeroX, HeroY));
  FFloorSway := 0;
  Assert.IsTrue(Abs(FScene.EyeAt(0.5).Y - Level) < 0.001, 'Drawn only: it has not moved');
end;

procedure TDiscSceneTests.TestTheEyeFallsWhenItIsLeftWithNothing;
begin
  StartAt(StandRate);
  TickTo(Settled);
  FFloorTill := 0;
  TickTo(Settled + 2);
  Assert.IsTrue(FScene.EyeAt(0).Y > 384, 'Below the screen');
end;

procedure TDiscSceneTests.TestOverAPitTheEyeIsGone;
begin
  FFloorTill := 0;
  StartAt(StandRate);
  var Opens: Integer := 0;
  while FScene.Seconds(0) < Settled do
  begin
    FScene.Tick(PointOf(HeroX, HeroY));
    Opens := Opens + Ord(FScene.EyeOpens or FScene.EyeLands);
  end;
  Assert.IsTrue(Opens = 0, 'It lands on nothing and looks at nobody');
  Assert.IsTrue(FScene.EyeAt(0).Y > 384, 'It is below the screen');
end;

procedure TDiscSceneTests.TestAClearEndsItAtOnce;
begin
  StartAt(StandRate);
  TickTo(LockAt);
  FScene.Clear;
  Assert.IsFalse(FScene.Running or FScene.HoldsWorld or FScene.Spares or FScene.Pulls,
    'Nothing of it holds');
end;

initialization
  TDUnitX.RegisterTestFixture(TDiscSceneTests);

end.
