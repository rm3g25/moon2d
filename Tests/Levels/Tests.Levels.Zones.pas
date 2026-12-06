{
  Tests.Levels.Zones - the zones of the campaign as data, and what a
  straight run brings the hero into one with.

  The zones: a level without the section has none; they are read in file
  order as written, a zone with no stage walked into; a zone off the
  level, one of an unknown stage, one with no title and one that comes no
  later than the zone before it raise. The levels shipped hold eleven.

  The weapon: none picked up before the zone's screen leaves the start
  weapon, a pickup on the screen itself counting for nothing; the last is
  on the latest screen, there the latest in the file; a pickup of another
  difficulty and a pickup that is no weapon are passed over. The gravel
  arena of level 2 is played with the minigun lying on screen 7, the Ram
  with the Duplet.

  The track: a screen's events change it after its triggers - the false
  ending hears the tunnels' track that the trial's victory brings, not the
  trial's own. The charge: the Ram's fight starts with what the door of
  screen 11 gave, and the door's own screen with none.

  The registry is monsters.json and the levels shipped are read beside the
  executable.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.Levels.Zones;

interface

uses
  DUnitX.TestFramework,
  Game.Config, Monsters.Defs, Levels.Defs, Levels.Zones;

type
  [TestFixture]
  TZoneReadTests = class
  private
    FFileName: string;
    function ZonesOf(const AZonesJson: string): TArray<TZoneDef>;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestNoSectionNoZones;
    [Test]
    procedure TestTheZonesAreReadAsWritten;
    [Test]
    procedure TestAZoneOffTheLevelRaises;
    [Test]
    procedure TestAnUnknownStageRaises;
    [Test]
    procedure TestAZoneWithNoTitleRaises;
    [Test]
    procedure TestAZoneNoLaterThanTheOneBeforeItRaises;
    [Test]
    procedure TestTheShippedLevelsHoldElevenZones;
  end;

  [TestFixture]
  TZoneArrivalTests = class
  private
    FMonsters: TMonsterRegistry;
    function WeaponAt(const AEntities: TArray<TEntityPlacement>;
      AScreen: Integer; ADifficulty: TDifficulty = dfNormal): string;
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;

    [Test]
    procedure TestNoPickupBeforeTheScreenLeavesTheStartWeapon;
    [Test]
    procedure TestTheLastPickupBeforeTheScreenIsTaken;
    [Test]
    procedure TestTheLatestScreenWinsOverTheFileOrder;
    [Test]
    procedure TestOnOneScreenTheLatestInTheFileWins;
    [Test]
    procedure TestAPickupOfAnotherDifficultyIsPassedOver;
    [Test]
    procedure TestAPickupThatIsNoWeaponIsPassedOver;
    [Test]
    procedure TestTheShippedZonesOfLevelTwoAreArmed;
    [Test]
    procedure TestTheFalseEndingHearsTheTrackOfTheVictory;
    [Test]
    procedure TestTheRamStartsWithTheChargeOfTheDoorBefore;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, Localization;

const
  LevelOneFile = 'level1.json';
  LevelTwoFile = 'level2.json';

function BinFile(const AName: string): string;
begin
  Result := TPath.Combine(ExtractFilePath(ParamStr(0)), AName);
end;

function Placed(const AMonsterId: string; AScreen: Integer;
  AGrades: TDifficultyGrades = [dfNormal, dfHard, dfWild]): TEntityPlacement;
begin
  Result := Default(TEntityPlacement);
  Result.MonsterId := AMonsterId;
  Result.Screen := AScreen;
  Result.Grades := AGrades;
end;

procedure TZoneReadTests.Setup;
begin
  FFileName := TPath.Combine(TPath.GetTempPath,
    'moon2d-zones-' + TGUID.NewGuid.ToString + '.json');
end;

procedure TZoneReadTests.TearDown;
begin
  if FileExists(FFileName) then
    DeleteFile(FFileName);
end;

// A level of three screens with AZonesJson in its root; '' - no zones
function TZoneReadTests.ZonesOf(const AZonesJson: string): TArray<TZoneDef>;
begin
  var Members := '';
  if AZonesJson <> '' then
    Members := ',"zones":[' + AZonesJson + ']';
  TFile.WriteAllText(FFileName,
    '{"id":"zones","tiles":{"screens":[{},{},{}]}' + Members + '}',
    TEncoding.UTF8);
  Result := ReadLevelZones(FFileName);
end;

procedure TZoneReadTests.TestNoSectionNoZones;
begin
  Assert.AreEqual(0, Integer(Length(ZonesOf(''))));
end;

procedure TZoneReadTests.TestTheZonesAreReadAsWritten;
begin
  var Zones := ZonesOf(
    '{"title":"Туннели","titleEn":"Tunnels","screen":1},' +
    '{"title":"Таран","titleEn":"The Ram","screen":3,"stage":"ram"},' +
    '{"title":"Хеншин","screen":3,"stage":"pastBunker"},' +
    '{"title":"Бой в воздухе","screen":3,"stage":"aboard"}');
  Assert.AreEqual(4, Integer(Length(Zones)), 'Count');
  Assert.AreEqual('Туннели', Zones[0].Title.Values[lgRussian], 'Title');
  Assert.AreEqual('Tunnels', Zones[0].Title.Values[lgEnglish], 'English');
  Assert.AreEqual(1, Zones[0].Screen, 'Screen');
  Assert.AreEqual(Ord(zsWalk), Ord(Zones[0].Stage), 'No stage - walked into');
  Assert.AreEqual(3, Zones[1].Screen, 'Screen of a stage');
  Assert.AreEqual(Ord(zsRam), Ord(Zones[1].Stage), 'ram');
  Assert.AreEqual(Ord(zsPastBunker), Ord(Zones[2].Stage), 'pastBunker');
  Assert.AreEqual(Ord(zsAboard), Ord(Zones[3].Stage), 'aboard');
end;

procedure TZoneReadTests.TestAZoneOffTheLevelRaises;
begin
  Assert.WillRaise(
    procedure
    begin
      ZonesOf('{"title":"A","screen":4}');
    end, EZoneError, 'Past the last screen');
  Assert.WillRaise(
    procedure
    begin
      ZonesOf('{"title":"A"}');
    end, EZoneError, 'No screen');
end;

procedure TZoneReadTests.TestAnUnknownStageRaises;
begin
  Assert.WillRaise(
    procedure
    begin
      ZonesOf('{"title":"A","screen":2,"stage":"bunker"}');
    end, EZoneError);
end;

procedure TZoneReadTests.TestAZoneWithNoTitleRaises;
begin
  Assert.WillRaise(
    procedure
    begin
      ZonesOf('{"screen":2}');
    end, EZoneError);
end;

procedure TZoneReadTests.TestAZoneNoLaterThanTheOneBeforeItRaises;
begin
  Assert.WillRaise(
    procedure
    begin
      ZonesOf('{"title":"A","screen":3},{"title":"B","screen":2}');
    end, EZoneError, 'An earlier screen');
  Assert.WillRaise(
    procedure
    begin
      ZonesOf('{"title":"A","screen":2},{"title":"B","screen":2}');
    end, EZoneError, 'The same screen and stage');
  Assert.WillRaise(
    procedure
    begin
      ZonesOf('{"title":"A","screen":3,"stage":"aboard"},' +
        '{"title":"B","screen":3,"stage":"pastBunker"}');
    end, EZoneError, 'An earlier stage');
end;

procedure TZoneReadTests.TestTheShippedLevelsHoldElevenZones;
begin
  var One := ReadLevelZones(BinFile(LevelOneFile));
  var Two := ReadLevelZones(BinFile(LevelTwoFile));
  Assert.AreEqual(4, Integer(Length(One)), 'Level 1');
  Assert.AreEqual(7, Integer(Length(Two)), 'Level 2');
  Assert.AreEqual(1, One[0].Screen, 'Level 1 opens with its first screen');
  Assert.AreEqual(1, Two[0].Screen, 'Level 2 opens with its first screen');
end;

procedure TZoneArrivalTests.SetupFixture;
begin
  FMonsters := TMonsterRegistry.Create;
  FMonsters.LoadFromFile(BinFile('monsters.json'));
end;

procedure TZoneArrivalTests.TearDownFixture;
begin
  FMonsters.Free;
end;

function TZoneArrivalTests.WeaponAt(const AEntities: TArray<TEntityPlacement>;
  AScreen: Integer; ADifficulty: TDifficulty): string;
begin
  Result := ZoneWeapon(AEntities, AScreen, ADifficulty, FMonsters);
end;

procedure TZoneArrivalTests.TestNoPickupBeforeTheScreenLeavesTheStartWeapon;
begin
  var Entities: TArray<TEntityPlacement> := [Placed('weaponShotgun', 3)];
  Assert.AreEqual('', WeaponAt(Entities, 1), 'Nothing before');
  Assert.AreEqual('', WeaponAt(Entities, 3), 'On the screen itself');
end;

procedure TZoneArrivalTests.TestTheLastPickupBeforeTheScreenIsTaken;
begin
  var Entities: TArray<TEntityPlacement> := [Placed('weaponShotgun', 3),
    Placed('weapon4', 7), Placed('weaponDuplet', 10)];
  Assert.AreEqual('weaponShotgun', WeaponAt(Entities, 7), 'Screen 7');
  Assert.AreEqual('weapon4', WeaponAt(Entities, 9), 'Screen 9');
  Assert.AreEqual('weaponDuplet', WeaponAt(Entities, 13), 'Screen 13');
end;

procedure TZoneArrivalTests.TestTheLatestScreenWinsOverTheFileOrder;
begin
  var Entities: TArray<TEntityPlacement> := [Placed('weaponDuplet', 5),
    Placed('weaponShotgun', 3)];
  Assert.AreEqual('weaponDuplet', WeaponAt(Entities, 9));
end;

procedure TZoneArrivalTests.TestOnOneScreenTheLatestInTheFileWins;
begin
  var Entities: TArray<TEntityPlacement> := [Placed('weaponShotgun', 3),
    Placed('weaponGrenade', 3)];
  Assert.AreEqual('weaponGrenade', WeaponAt(Entities, 9));
end;

procedure TZoneArrivalTests.TestAPickupOfAnotherDifficultyIsPassedOver;
begin
  var Entities: TArray<TEntityPlacement> := [Placed('weaponShotgun', 3),
    Placed('weapon4', 7, [dfHard])];
  Assert.AreEqual('weaponShotgun', WeaponAt(Entities, 9, dfNormal), 'Normal');
  Assert.AreEqual('weapon4', WeaponAt(Entities, 9, dfHard), 'Hard');
end;

procedure TZoneArrivalTests.TestAPickupThatIsNoWeaponIsPassedOver;
begin
  var Entities: TArray<TEntityPlacement> := [Placed('weaponShotgun', 3),
    Placed('medkit', 5), Placed('gravel', 6)];
  Assert.AreEqual('weaponShotgun', WeaponAt(Entities, 9));
end;

procedure TZoneArrivalTests.TestTheShippedZonesOfLevelTwoAreArmed;
const
  Weapons: array [0..6] of string = ('', 'weaponShotgun', 'weapon4',
    'weapon4', 'weaponDuplet', 'weaponDuplet', 'weaponDuplet');
begin
  var Zones := ReadLevelZones(BinFile(LevelTwoFile));
  Assert.AreEqual(Length(Weapons), Length(Zones), 'Zones');
  var Level := TLevel.Create;
  try
    Level.LoadFromFile(BinFile(LevelTwoFile));
    for var i := 0 to High(Zones) do
      Assert.AreEqual(Weapons[i],
        WeaponAt(Level.Entities, Zones[i].Screen),
        Zones[i].Title.Values[lgEnglish]);
  finally
    Level.Free;
  end;
end;

procedure TZoneArrivalTests.TestTheFalseEndingHearsTheTrackOfTheVictory;
const
  // The false ending of level 2, past the gravel arena of screen 9
  FalseEndingScreen = 10;
  VictoryTrack = 'lunar.ogg';
begin
  var Level := TLevel.Create;
  try
    Level.LoadFromFile(BinFile(LevelTwoFile));
    Assert.AreEqual(VictoryTrack,
      ZoneMusic(Level, FalseEndingScreen, dfNormal));
  finally
    Level.Free;
  end;
end;

procedure TZoneArrivalTests.TestTheRamStartsWithTheChargeOfTheDoorBefore;
const
  // The door of screen 11 opens as it gives 5 of the form's charge
  DoorScreen = 11;
  RamScreen = 13;
  DoorCharge = 5;
begin
  var Level := TLevel.Create;
  try
    Level.LoadFromFile(BinFile(LevelTwoFile));
    Assert.AreEqual(0, ZoneEnergy(Level, DoorScreen), 'The door''s screen');
    Assert.AreEqual(DoorCharge, ZoneEnergy(Level, RamScreen), 'The Ram');
  finally
    Level.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TZoneReadTests);
  TDUnitX.RegisterTestFixture(TZoneArrivalTests);

end.
