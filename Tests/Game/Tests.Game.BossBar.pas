{
  Tests.Game.BossBar - the bar of a boss's lives along the top of the
  screen: down as the hero meets the boss, full, less with every wound,
  empty and unshaken between its two rows, filled as its shell comes back,
  up after its death, and gone at once with the screen.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.Game.BossBar;

interface

uses
  DUnitX.TestFramework,
  Monsters, Game.BossBar, Tests.Rooms;

type
  [TestFixture]
  TBossBarTests = class
  private
    FRoom: TRoom;
    FBar: TBossBar;
    FBoss: TMonster;
    procedure TickTimes(ACount: Integer);
    procedure EndTheFirstRow;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestNoBossNoBar;
    [Test]
    procedure TestItComesDownThenLightsAndIsFull;
    [Test]
    procedure TestAWoundTakesOfItAndFlashes;
    [Test]
    procedure TestBetweenTheRowsItIsEmptyAndFillsWithTheShell;
    [Test]
    procedure TestAShotBetweenTheRowsDoesNotFlashIt;
    [Test]
    procedure TestAfterTheDeathItGoesUpEmpty;
    [Test]
    procedure TestItGoesWithTheScreen;
    [Test]
    procedure TestADeadBossBringsNoBar;
  end;

implementation

uses
  System.SysUtils,
  Levels.Defs, Game.HullLives;

const
  SecondRow = 120; // on normal
  FirstRow = 20;

procedure TBossBarTests.Setup;
begin
  FRoom := RoomFromRows(RoomRowsOf(0, 0, 0, 0));
  var Placement := Default(TEntityPlacement);
  Placement.MonsterId := 'boss1';
  Placement.X := 8;
  Placement.Y := 5;
  Placement.Overrides.HasLives := True;
  Placement.Overrides.Lives := SecondRow + FirstRow;
  FBoss := FRoom.Place(Placement);
  FBar := TBossBar.Create;
end;

procedure TBossBarTests.TearDown;
begin
  FreeAndNil(FBar);
  FreeAndNil(FRoom);
end;

// The bar alone: a boss that ticks would shoot, and there are no bullets
procedure TBossBarTests.TickTimes(ACount: Integer);
begin
  for var i := 1 to ACount do
    FBar.Tick(FBoss);
end;

procedure TBossBarTests.EndTheFirstRow;
begin
  FBoss.TakeDamage(0, FirstRow, nil);
end;

procedure TBossBarTests.TestNoBossNoBar;
begin
  FBar.Tick(nil);

  Assert.IsFalse(FBar.Bar(1).Shown);
end;

procedure TBossBarTests.TestItComesDownThenLightsAndIsFull;
begin
  TickTimes(1);
  Assert.IsTrue(FBar.Bar(1).Shown, 'it is not shown');
  Assert.IsTrue(FBar.Bar(1).Drop < 0.5, 'it is in its place at once');
  Assert.AreEqual(0, FBar.Bar(1).Lit, 'lit before it is down');

  TickTimes(HullBarDropTicks + HullBarBootTicks);

  Assert.IsTrue(FBar.Bar(1).Drop = 1, 'it is not down');
  Assert.AreEqual(HullBarCells, FBar.Bar(1).Lit, 'not all lit');
  Assert.IsTrue(FBar.Bar(1).Share = 1, 'it is not full');
end;

procedure TBossBarTests.TestAWoundTakesOfItAndFlashes;
begin
  TickTimes(1);
  Assert.AreEqual(HullBarHitTicks, FBar.Bar(1).HitTicks, 'a flash unasked');

  FBoss.TakeDamage(0, FirstRow div 2, nil);
  TickTimes(1);

  Assert.IsTrue(FBar.Bar(1).Share = 0.5, 'half the row is not half the bar');
  Assert.AreEqual(0, FBar.Bar(1).HitTicks, 'no flash');
end;

procedure TBossBarTests.TestBetweenTheRowsItIsEmptyAndFillsWithTheShell;
begin
  EndTheFirstRow;
  TickTimes(1);
  Assert.IsTrue(FBar.Bar(1).Share = 0, 'it is not empty');

  FBoss.Gather(0.5);
  TickTimes(1);
  Assert.IsTrue(FBar.Bar(1).Share = 0.5, 'it does not fill');
end;

procedure TBossBarTests.TestAShotBetweenTheRowsDoesNotFlashIt;
begin
  EndTheFirstRow;
  FBoss.TakeDamage(0, 1, nil);
  TickTimes(1);

  Assert.AreEqual(HullBarHitTicks, FBar.Bar(1).HitTicks);
end;

procedure TBossBarTests.TestAfterTheDeathItGoesUpEmpty;
const
  LongEnough = 100;
begin
  TickTimes(HullBarDropTicks + HullBarBootTicks);
  FBoss.Smite(nil);
  TickTimes(2);
  Assert.IsTrue(FBar.Bar(1).Shown, 'it is gone with the blow');
  Assert.IsTrue(FBar.Bar(1).Share = 0, 'it is not empty');

  TickTimes(LongEnough);
  Assert.IsFalse(FBar.Bar(1).Shown, 'it stays');
end;

procedure TBossBarTests.TestItGoesWithTheScreen;
begin
  TickTimes(HullBarDropTicks);
  FBar.Tick(nil);
  Assert.IsFalse(FBar.Bar(1).Shown, 'it hangs over another screen');

  TickTimes(1);
  Assert.IsTrue(FBar.Bar(1).Drop < 0.5, 'it does not come down anew');
end;

procedure TBossBarTests.TestADeadBossBringsNoBar;
begin
  FBoss.Smite(nil);
  TickTimes(HullBarDropTicks);

  Assert.IsFalse(FBar.Bar(1).Shown);
end;

initialization
  TDUnitX.RegisterTestFixture(TBossBarTests);

end.
