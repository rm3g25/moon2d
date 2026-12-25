{
  Tests.Game.Upheaval - the clock of a great death: the well deepens
  through its gathering, stands at its full through the hold, falls in on
  itself and is kept so through the dark; the light goes with it, all but
  gone in the dark, and is back right after the blow; the blow is told
  once, on its tick, and lets the bend go; the wave goes out from it and
  the echo later; on the crest the world goes at less than a quarter of its
  pace and no other time; it is over by itself once the waves are gone, and
  a clear ends it at once.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.Game.Upheaval;

interface

uses
  DUnitX.TestFramework,
  Game.Upheaval;

type
  [TestFixture]
  TUpheavalTests = class
  private
    FUpheaval: TUpheaval;
    procedure TickOn(ATicks: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestIdleItBendsNothingAndKeepsThePace;
    [Test]
    procedure TestTheWellGathersHoldsAndFalls;
    [Test]
    procedure TestTheDarkKeepsTheBend;
    [Test]
    procedure TestTheBlowLetsTheBendGo;
    [Test]
    procedure TestTheLightGoesDeeperStageByStage;
    [Test]
    procedure TestTheBlowGivesTheLightBack;
    [Test]
    procedure TestTheBlowIsToldOnce;
    [Test]
    procedure TestTheEchoComesAfterTheWave;
    [Test]
    procedure TestOnlyTheCrestSlowsTheWorld;
    [Test]
    procedure TestItEndsByItself;
    [Test]
    procedure TestAClearEndsItAtOnce;
    [Test]
    procedure TestAPlanOfNoLengthStrikesOnTheFirstTick;
  end;

implementation

uses
  Sdl2.Core;

const
  TicksPerSecond = 33;
  Slack = 1e-4;
  // Whole seconds, so that every stage ends on a tick
  Plan: TUpheavalPlan = (Gather: 2; Hold: 1; Fall: 1; Dark: 1);
  BlowTick = 5 * TicksPerSecond;

procedure TUpheavalTests.Setup;
begin
  FUpheaval := TUpheaval.Create;
end;

procedure TUpheavalTests.TearDown;
begin
  FUpheaval.Free;
end;

procedure TUpheavalTests.TickOn(ATicks: Integer);
begin
  for var i := 1 to ATicks do
    FUpheaval.Tick;
end;

function SomeHeart: TSdlFPoint;
begin
  Result.X := 248;
  Result.Y := 120;
end;

procedure TUpheavalTests.TestIdleItBendsNothingAndKeepsThePace;
begin
  FUpheaval.Tick;
  Assert.IsTrue(FUpheaval.BendAt(0).Still, 'Nothing bends');
  Assert.IsTrue(FUpheaval.Pace = 1, 'The world goes as ever');
  Assert.IsFalse(FUpheaval.Struck, 'No blow');
end;

procedure TUpheavalTests.TestTheWellGathersHoldsAndFalls;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(TicksPerSecond);
  Assert.IsTrue(Abs(FUpheaval.BendAt(0).Well - 0.5) < Slack, 'Half gathered: half deep');
  Assert.IsTrue(FUpheaval.BendAt(0).Heart.X = SomeHeart.X, 'About its heart');

  TickOn(TicksPerSecond + TicksPerSecond div 2);
  Assert.IsTrue(Abs(FUpheaval.BendAt(0).Well - 1) < Slack, 'Held at its full');
  Assert.IsTrue(FUpheaval.BendAt(0).Fall = 0, 'Not falling yet');

  TickOn(TicksPerSecond);
  var Falling := FUpheaval.BendAt(0);
  Assert.IsTrue((Falling.Fall > 0.4) and (Falling.Fall < 0.6), 'Half fallen');
end;

procedure TUpheavalTests.TestTheDarkKeepsTheBend;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick - 1);
  var Kept := FUpheaval.BendAt(0);
  Assert.IsTrue((Kept.Well = 1) and (Kept.Fall = 1), 'Drawn in to the last tick of the dark');
end;

procedure TUpheavalTests.TestTheBlowLetsTheBendGo;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick);
  Assert.IsTrue(FUpheaval.BendAt(0).Well > 0.99, 'No leap on the blow itself');
  TickOn(3);
  var Letting := FUpheaval.BendAt(0);
  Assert.IsTrue((Letting.Well > 0.2) and (Letting.Well < 0.8), 'Half let go');
  TickOn(5);
  Assert.IsTrue(FUpheaval.BendAt(0).Well = 0, 'Free in a quarter of a second');
  Assert.IsTrue(FUpheaval.BendAt(0).Fall = 0, 'All of it');
end;

procedure TUpheavalTests.TestTheLightGoesDeeperStageByStage;
begin
  Assert.IsTrue(FUpheaval.GloomAt(0) = 0, 'Idle: full light');
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(TicksPerSecond);
  Assert.IsTrue(Abs(FUpheaval.GloomAt(0) - 0.31) < Slack, 'Half gathered: half its gloom');
  TickOn(TicksPerSecond + TicksPerSecond div 2);
  Assert.IsTrue(Abs(FUpheaval.GloomAt(0) - 0.62) < Slack, 'Held');
  TickOn(TicksPerSecond);
  Assert.IsTrue(FUpheaval.GloomAt(0) > 0.7, 'Falling: darker');
  TickOn(TicksPerSecond);
  Assert.IsTrue(Abs(FUpheaval.GloomAt(0) - 0.93) < Slack, 'The dark: next to no light');
end;

procedure TUpheavalTests.TestTheBlowGivesTheLightBack;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick + 2);
  Assert.IsTrue(FUpheaval.GloomAt(0) = 0, 'Two ticks on');
end;

procedure TUpheavalTests.TestTheBlowIsToldOnce;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick - 1);
  Assert.IsFalse(FUpheaval.Struck, 'A tick before');
  FUpheaval.Tick;
  Assert.IsTrue(FUpheaval.Struck, 'On its tick');
  FUpheaval.Tick;
  Assert.IsFalse(FUpheaval.Struck, 'A tick after');
end;

procedure TUpheavalTests.TestTheEchoComesAfterTheWave;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick + 3);
  var Early := FUpheaval.BendAt(0);
  Assert.IsTrue(Early.Waves[0].Height > 0, 'The wave is out');
  Assert.IsTrue(Early.Waves[1].Height = 0, 'The echo is not');
  TickOn(6);
  var Late := FUpheaval.BendAt(0);
  Assert.IsTrue(Late.Waves[1].Height > 0, 'The echo follows');
  Assert.IsTrue(Late.Waves[1].Reach < Late.Waves[0].Reach, 'Behind it');
  Assert.IsTrue(Late.Waves[0].Reach > Early.Waves[0].Reach, 'The wave goes on');
end;

procedure TUpheavalTests.TestOnlyTheCrestSlowsTheWorld;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick);
  Assert.IsTrue(FUpheaval.Pace = 1, 'The blow lands at full pace');
  TickOn(4);
  Assert.IsTrue(FUpheaval.Pace < 0.25, 'On the crest time all but stops');
  TickOn(6);
  Assert.IsTrue(FUpheaval.Pace = 1, 'Then lets go');
end;

procedure TUpheavalTests.TestItEndsByItself;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick + 4 * TicksPerSecond);
  Assert.IsFalse(FUpheaval.Running, 'Over');
  Assert.IsTrue(FUpheaval.BendAt(0).Still, 'And still');
end;

procedure TUpheavalTests.TestAClearEndsItAtOnce;
begin
  FUpheaval.Start(SomeHeart, Plan);
  TickOn(BlowTick + 4);
  FUpheaval.Clear;
  Assert.IsTrue(FUpheaval.BendAt(0).Still, 'Nothing bends');
  Assert.IsTrue(FUpheaval.Pace = 1, 'The world is not left slow');
end;

procedure TUpheavalTests.TestAPlanOfNoLengthStrikesOnTheFirstTick;
begin
  FUpheaval.Start(SomeHeart, Default(TUpheavalPlan));
  FUpheaval.Tick;
  Assert.IsTrue(FUpheaval.Struck, 'At once');
end;

initialization
  TDUnitX.RegisterTestFixture(TUpheavalTests);

end.
