{
  Tests.Pads.Swing - a pad struck by a blast: thrown away from its heart
  at once, back past its place and out again by less, as wide wherever it
  is; still for good after five seconds.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.Pads.Swing;

interface

uses
  DUnitX.TestFramework,
  Sdl2.Core, Pads.Swing;

type
  [TestFixture]
  TPadSwingTests = class
  private
    FSwing: TPadSwing;
    procedure StartAt(AAcross, ADown: Single);
    procedure TickOn(ATicks: Integer);
    function OffsetX: Double;
    function OffsetY: Double;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure TestNeverStruckItHangsStill;
    [Test]
    procedure TestItGoesAtOnce;
    [Test]
    procedure TestItIsThrownSoFar;
    [Test]
    procedure TestItComesBackPastItsPlace;
    [Test]
    procedure TestFarOrNearItSwingsAsWide;
    [Test]
    procedure TestItLeansTheWayItGoesBetweenTheTicksToo;
    [Test]
    procedure TestItIsOverAndStill;
    [Test]
    procedure TestOnTheHeartItIsThrownDown;
  end;

implementation

const
  Over = 5 * 33;

function PointOf(AX, AY: Single): TSdlFPoint;
begin
  Result.X := AX;
  Result.Y := AY;
end;

procedure TPadSwingTests.Setup;
begin
  FSwing.Rewind;
end;

// The pad so far from the heart
procedure TPadSwingTests.StartAt(AAcross, ADown: Single);
begin
  FSwing.Start(PointOf(248, 120), PointOf(248 + AAcross, 120 + ADown));
end;

procedure TPadSwingTests.TickOn(ATicks: Integer);
begin
  for var i := 1 to ATicks do
    FSwing.Tick;
end;

function TPadSwingTests.OffsetX: Double;
var
  Y: Double;
begin
  FSwing.Offset(Result, Y);
end;

function TPadSwingTests.OffsetY: Double;
var
  X: Double;
begin
  FSwing.Offset(X, Result);
end;

procedure TPadSwingTests.TestNeverStruckItHangsStill;
begin
  TickOn(3);
  Assert.IsFalse(FSwing.Swings, 'No swing');
  Assert.IsTrue((OffsetX = 0) and (OffsetY = 0), 'In its place');
  Assert.IsTrue(FSwing.LeanAt(1) = 0, 'Level');
end;

procedure TPadSwingTests.TestItGoesAtOnce;
begin
  StartAt(100, 0);
  Assert.IsTrue(FSwing.Swings and (OffsetX = 0), 'Struck, and in its place yet');
  TickOn(1);
  Assert.IsTrue(OffsetX > 1, 'Thrown');
end;

// 11 * e^(-0.9 * 6/33) * sin(7.5 * 6/33)
procedure TPadSwingTests.TestItIsThrownSoFar;
begin
  StartAt(80, 60);
  TickOn(6);
  Assert.IsTrue(Abs(OffsetX - 0.8 * 9.1399) < 0.01, 'Across');
  Assert.IsTrue(Abs(OffsetY - 0.6 * 9.1399) < 0.01, 'Down');
end;

procedure TPadSwingTests.TestItComesBackPastItsPlace;
begin
  StartAt(100, 0);
  TickOn(7);
  var Thrown: Double := OffsetX;
  TickOn(14);
  var Back: Double := OffsetX;
  TickOn(14);
  Assert.IsTrue(Back < 0, 'Past its place');
  Assert.IsTrue(-Back < Thrown, 'By less');
  Assert.IsTrue((OffsetX > 0) and (OffsetX < -Back), 'And out again, by less yet');
end;

procedure TPadSwingTests.TestFarOrNearItSwingsAsWide;
begin
  StartAt(60, 0);
  TickOn(6);
  var Close: Double := OffsetX;
  StartAt(240, 0);
  TickOn(6);
  Assert.IsTrue(Abs(Close - OffsetX) < 0.001, 'The blast is one for all');
end;

procedure TPadSwingTests.TestItLeansTheWayItGoesBetweenTheTicksToo;
begin
  StartAt(-100, 0);
  TickOn(4);
  Assert.IsTrue(FSwing.LeanAt(1) < 0, 'To the left: counterclockwise');
  Assert.IsTrue(FSwing.LeanAt(0.5) < FSwing.LeanAt(0), 'Halfway farther than a tick ago');
  Assert.IsTrue(FSwing.LeanAt(0.5) > FSwing.LeanAt(1), 'And not there yet');
end;

procedure TPadSwingTests.TestItIsOverAndStill;
begin
  StartAt(30, 0);
  TickOn(Over - 1);
  Assert.IsTrue(Abs(OffsetX) < 0.05, 'It ends with no leap');
  TickOn(1);
  Assert.IsFalse(FSwing.Swings, 'Over');
  Assert.IsTrue(OffsetX = 0, 'In its place');
end;

procedure TPadSwingTests.TestOnTheHeartItIsThrownDown;
begin
  StartAt(0, 0);
  TickOn(6);
  Assert.IsTrue((OffsetX = 0) and (OffsetY > 5), 'Some way must be');
end;

initialization
  TDUnitX.RegisterTestFixture(TPadSwingTests);

end.
