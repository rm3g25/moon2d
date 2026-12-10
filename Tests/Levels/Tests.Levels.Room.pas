{
  Tests.Levels.Room - what a level makes of the part of the screen it is
  played in and of a hero in art of its own: with no "room" the sides are
  the screen's, a room is read in cells and kept in units, and the load
  turns down one past the grid or of no width; with no "hero" the game's
  own stands, a hero is read whole, its gun only where it names one, and
  the load turns down a shoulder that is not two numbers. A level that
  names no backdrop has none.

  The level is loaded from a one-screen room with the members of the test
  in its root. Where the door stands and how the arm turns are the game's
  and are seen live.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.Levels.Room;

interface

uses
  DUnitX.TestFramework,
  Levels.Defs;

type
  [TestFixture]
  TLevelRoomTests = class
  private
    FLevel: TLevel;
  public
    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestLevelWithoutRoomSpansTheScreen;
    [Test]
    procedure TestRoomIsKeptInUnits;
    [Test]
    procedure TestRoomPastTheGridFailsToLoad;
    [Test]
    procedure TestRoomOfNoWidthFailsToLoad;
    [Test]
    procedure TestLevelWithoutHeroKeepsTheGamesOwn;
    [Test]
    procedure TestHeroLookIsReadWhole;
    [Test]
    procedure TestHeroThatNamesNoWeaponIsGivenNone;
    [Test]
    procedure TestShoulderOfOneNumberFailsToLoad;
    [Test]
    procedure TestLevelThatNamesNoBackdropHasNone;
  end;

implementation

uses
  System.SysUtils,
  Render.Sprites,
  Tests.Rooms;

const
  HeroJson = '"hero":{"set":"own","shoulder":[20,9],"sink":1,'
    + '"muzzleReach":12,"weapon":{"weaponType":1,"fireCooldown":50,'
    + '"bulletSpeed":8,"bulletGravity":1}}';

function EmptyRoom: TArray<string>;
begin
  Result := RoomRowsOf(0, 0, 0, 0);
end;

// By value, not const: an anonymous method captures it
procedure ExpectLoadFails(ASections, AWhat: string);
begin
  Assert.WillRaise(
    procedure
    begin
      LevelFromRows(EmptyRoom, ASections).Free;
    end, ELevelError, AWhat);
end;

procedure TLevelRoomTests.TearDown;
begin
  FreeAndNil(FLevel);
end;

procedure TLevelRoomTests.TestLevelWithoutRoomSpansTheScreen;
begin
  FLevel := LevelFromRows(EmptyRoom, '');
  Assert.AreEqual(0, FLevel.Room.Left, 'The left side is the screen''s');
  Assert.AreEqual(RoomCols * TileSize, FLevel.Room.Right,
    'The right side is the screen''s');
end;

procedure TLevelRoomTests.TestRoomIsKeptInUnits;
begin
  FLevel := LevelFromRows(EmptyRoom, '"room":{"left":3,"right":13}');
  Assert.AreEqual(3 * TileSize, FLevel.Room.Left, 'Cells in, units out');
  Assert.AreEqual(13 * TileSize, FLevel.Room.Right, 'Cells in, units out');
end;

procedure TLevelRoomTests.TestRoomPastTheGridFailsToLoad;
begin
  ExpectLoadFails('"room":{"left":3,"right":17}', 'A room wider than the grid');
  ExpectLoadFails('"room":{"left":-1,"right":13}', 'A room left of the grid');
end;

procedure TLevelRoomTests.TestRoomOfNoWidthFailsToLoad;
begin
  ExpectLoadFails('"room":{"left":8,"right":8}', 'A room of no width');
end;

procedure TLevelRoomTests.TestLevelWithoutHeroKeepsTheGamesOwn;
begin
  FLevel := LevelFromRows(EmptyRoom, '');
  Assert.IsFalse(FLevel.HeroLook.Custom, 'With no "hero" the game''s own stands');
  Assert.IsFalse(FLevel.HeroLook.Gun.Given, 'And no gun is put in his hands');
end;

procedure TLevelRoomTests.TestHeroLookIsReadWhole;
begin
  FLevel := LevelFromRows(EmptyRoom, HeroJson);
  var Look := FLevel.HeroLook;
  Assert.IsTrue(Look.Custom, 'A hero with a set is the level''s own');
  Assert.AreEqual('own', Look.SetName);
  Assert.AreEqual(20, Look.ShoulderX);
  Assert.AreEqual(9, Look.ShoulderY);
  Assert.AreEqual(1, Look.Sink);
  Assert.AreEqual(12, Look.MuzzleReach);
  Assert.IsTrue(Look.Gun.Given, 'The weapon named is given');
  Assert.AreEqual(1, Look.Gun.WeaponType);
  Assert.AreEqual(50, Look.Gun.FireCooldown);
  Assert.AreEqual(8, Look.Gun.BulletSpeed);
  Assert.AreEqual(1, Look.Gun.BulletGravity);
end;

procedure TLevelRoomTests.TestHeroThatNamesNoWeaponIsGivenNone;
begin
  FLevel := LevelFromRows(EmptyRoom, '"hero":{"set":"own","shoulder":[20,9]}');
  Assert.IsFalse(FLevel.HeroLook.Gun.Given, 'He starts with the pistol of 2008');
  Assert.AreEqual(0, FLevel.HeroLook.Sink, 'An unnamed sink is none');
  Assert.AreEqual(0, FLevel.HeroLook.MuzzleReach, 'An unnamed reach is none');
end;

procedure TLevelRoomTests.TestShoulderOfOneNumberFailsToLoad;
begin
  ExpectLoadFails('"hero":{"set":"own","shoulder":[20]}',
    'A shoulder of one number');
end;

procedure TLevelRoomTests.TestLevelThatNamesNoBackdropHasNone;
begin
  FLevel := LevelFromRows(EmptyRoom, '');
  Assert.IsFalse(FLevel.HasBackdrops, 'The room of the tests names none');
end;

initialization
  TDUnitX.RegisterTestFixture(TLevelRoomTests);

end.
