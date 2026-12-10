{
  Tests.Game.Config - the player's volumes in the config layers: full with
  no file at all; the settings over the shipped file; a value out of range
  takes the nearest end; a saved volume reads back; saving one key keeps
  the others.

  The campaign's slot: none with no settings; a campaign saved reads back,
  its name in any letters; a zone reached keeps the name; a new campaign
  takes the slot whole; the slot keeps the other keys and they keep it; a
  long name is cut, an empty one is the default, a zone below one means no
  campaign; the game played to its end is no part of the slot - none with
  no settings, and a new campaign leaves it won.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.Game.Config;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TConfigVolumeTests = class
  private
    FFolder: string;
    function FileIn(const AName: string): string;
    procedure WriteFile(const AName, AText: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestNoFilesGiveFullVolumes;
    [Test]
    procedure TestTheSettingsOverrideTheShippedVolumes;
    [Test]
    procedure TestAVolumeOutOfRangeTakesTheNearestEnd;
    [Test]
    procedure TestSavedVolumesReadBack;
    [Test]
    procedure TestSavingAVolumeKeepsTheOtherKeys;
  end;

  [TestFixture]
  TConfigCampaignTests = class
  private
    FFolder: string;
    function SettingsFile: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestNoSettingsNoCampaign;
    [Test]
    procedure TestASavedCampaignReadsBack;
    [Test]
    procedure TestAZoneReachedKeepsTheName;
    [Test]
    procedure TestANewCampaignTakesTheSlotWhole;
    [Test]
    procedure TestTheSlotAndTheOtherKeysKeepEachOther;
    [Test]
    procedure TestALongNameIsCut;
    [Test]
    procedure TestAnEmptyNameIsTheDefault;
    [Test]
    procedure TestAZoneBelowOneMeansNoCampaign;
    [Test]
    procedure TestNoSettingsNoGameWon;
    [Test]
    procedure TestAGameWonOutlivesANewCampaign;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, Game.Config;

function Campaign(const AName: string; AZone: Integer): TCampaignSave;
begin
  Result.Name := AName;
  Result.Zone := AZone;
end;

procedure TConfigVolumeTests.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, TPath.GetGUIDFileName);
  ForceDirectories(FFolder);
end;

procedure TConfigVolumeTests.TearDown;
begin
  TDirectory.Delete(FFolder, True);
end;

function TConfigVolumeTests.FileIn(const AName: string): string;
begin
  Result := TPath.Combine(FFolder, AName);
end;

procedure TConfigVolumeTests.WriteFile(const AName, AText: string);
begin
  TFile.WriteAllText(FileIn(AName), AText, TEncoding.UTF8);
end;

procedure TConfigVolumeTests.TestNoFilesGiveFullVolumes;
begin
  var Config := LoadGameConfig(FileIn('config.json'), FileIn('settings.json'));
  Assert.AreEqual(Integer(VolumeSteps), Integer(Config.MusicVolume), 'Music');
  Assert.AreEqual(Integer(VolumeSteps), Integer(Config.SoundVolume), 'Sounds');
end;

procedure TConfigVolumeTests.TestTheSettingsOverrideTheShippedVolumes;
begin
  WriteFile('config.json', '{"audio": {"music": 7, "sounds": 6}}');
  WriteFile('settings.json', '{"audio": {"music": 2}}');
  var Config := LoadGameConfig(FileIn('config.json'), FileIn('settings.json'));
  Assert.AreEqual(2, Integer(Config.MusicVolume), 'Music from the settings');
  Assert.AreEqual(6, Integer(Config.SoundVolume), 'Sounds from the shipped');
end;

procedure TConfigVolumeTests.TestAVolumeOutOfRangeTakesTheNearestEnd;
begin
  WriteFile('settings.json', '{"audio": {"music": -3, "sounds": 99}}');
  var Config := LoadGameConfig(FileIn('config.json'), FileIn('settings.json'));
  Assert.AreEqual(0, Integer(Config.MusicVolume), 'Below');
  Assert.AreEqual(Integer(VolumeSteps), Integer(Config.SoundVolume), 'Above');
end;

procedure TConfigVolumeTests.TestSavedVolumesReadBack;
begin
  var Settings := FileIn('settings.json');
  SaveMusicVolume(Settings, 0);
  SaveSoundVolume(Settings, 4);
  var Config := LoadGameConfig(FileIn('config.json'), Settings);
  Assert.AreEqual(0, Integer(Config.MusicVolume), 'Music');
  Assert.AreEqual(4, Integer(Config.SoundVolume), 'Sounds');
end;

procedure TConfigVolumeTests.TestSavingAVolumeKeepsTheOtherKeys;
begin
  var Settings := FileIn('settings.json');
  SaveGameDifficulty(Settings, dfWild);
  SaveMusicVolume(Settings, 3);
  var Config := LoadGameConfig(FileIn('config.json'), Settings);
  Assert.AreEqual(Ord(dfWild), Ord(Config.Difficulty), 'Difficulty');
  Assert.AreEqual(3, Integer(Config.MusicVolume), 'Music');
end;

procedure TConfigCampaignTests.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, TPath.GetGUIDFileName);
  ForceDirectories(FFolder);
end;

procedure TConfigCampaignTests.TearDown;
begin
  TDirectory.Delete(FFolder, True);
end;

function TConfigCampaignTests.SettingsFile: string;
begin
  Result := TPath.Combine(FFolder, 'settings.json');
end;

// The slot as the settings over no shipped file give it
function LoadCampaign(const ASettingsFile: string): TCampaignSave;
begin
  Result := LoadGameConfig(TPath.Combine(ExtractFileDir(ASettingsFile),
    'config.json'), ASettingsFile).Campaign;
end;

procedure TConfigCampaignTests.TestNoSettingsNoCampaign;
begin
  var Slot := LoadCampaign(SettingsFile);
  Assert.IsFalse(Slot.Exists, 'No campaign');
  Assert.AreEqual(0, Slot.Zone, 'Zone');
  Assert.AreEqual(DefaultCampaignName, Slot.Name, 'Name');
end;

procedure TConfigCampaignTests.TestASavedCampaignReadsBack;
begin
  SaveCampaign(SettingsFile, Campaign('Илья', 7));
  var Slot := LoadCampaign(SettingsFile);
  Assert.IsTrue(Slot.Exists, 'A campaign');
  Assert.AreEqual('Илья', Slot.Name, 'Name');
  Assert.AreEqual(7, Slot.Zone, 'Zone');
end;

procedure TConfigCampaignTests.TestAZoneReachedKeepsTheName;
begin
  SaveCampaign(SettingsFile, Campaign('Ilia', 3));
  SaveCampaignZone(SettingsFile, 5);
  var Slot := LoadCampaign(SettingsFile);
  Assert.AreEqual('Ilia', Slot.Name, 'Name');
  Assert.AreEqual(5, Slot.Zone, 'Zone');
end;

procedure TConfigCampaignTests.TestANewCampaignTakesTheSlotWhole;
begin
  SaveCampaign(SettingsFile, Campaign('Ilia', 9));
  SaveCampaign(SettingsFile, Campaign('Sasha', 1));
  var Slot := LoadCampaign(SettingsFile);
  Assert.AreEqual('Sasha', Slot.Name, 'Name');
  Assert.AreEqual(1, Slot.Zone, 'Zone');
end;

procedure TConfigCampaignTests.TestTheSlotAndTheOtherKeysKeepEachOther;
begin
  SaveGameDifficulty(SettingsFile, dfHard);
  SaveCampaign(SettingsFile, Campaign('Ilia', 4));
  SaveMusicVolume(SettingsFile, 2);
  var Config := LoadGameConfig(TPath.Combine(FFolder, 'config.json'),
    SettingsFile);
  Assert.AreEqual(Ord(dfHard), Ord(Config.Difficulty), 'Difficulty');
  Assert.AreEqual(2, Integer(Config.MusicVolume), 'Music');
  Assert.AreEqual('Ilia', Config.Campaign.Name, 'Name');
  Assert.AreEqual(4, Config.Campaign.Zone, 'Zone');
end;

procedure TConfigCampaignTests.TestNoSettingsNoGameWon;
begin
  Assert.IsFalse(LoadCampaign(SettingsFile).Complete);
end;

procedure TConfigCampaignTests.TestAGameWonOutlivesANewCampaign;
begin
  SaveCampaign(SettingsFile, Campaign('Ilia', 11));
  SaveCampaignComplete(SettingsFile);
  SaveCampaign(SettingsFile, Campaign('Sasha', 1));
  var Slot := LoadCampaign(SettingsFile);
  Assert.IsTrue(Slot.Complete, 'Won once, won for good');
  Assert.AreEqual('Sasha', Slot.Name, 'Name');
  Assert.AreEqual(1, Slot.Zone, 'Zone');
end;

procedure TConfigCampaignTests.TestALongNameIsCut;
begin
  TFile.WriteAllText(SettingsFile,
    '{"campaign": {"name": "Alexander the Great", "zone": 2}}',
    TEncoding.UTF8);
  Assert.AreEqual(MaxCampaignNameLength, Length(LoadCampaign(SettingsFile).Name));
end;

procedure TConfigCampaignTests.TestAnEmptyNameIsTheDefault;
begin
  TFile.WriteAllText(SettingsFile, '{"campaign": {"name": "  ", "zone": 2}}',
    TEncoding.UTF8);
  Assert.AreEqual(DefaultCampaignName, LoadCampaign(SettingsFile).Name);
end;

procedure TConfigCampaignTests.TestAZoneBelowOneMeansNoCampaign;
begin
  TFile.WriteAllText(SettingsFile, '{"campaign": {"name": "Ilia", "zone": -4}}',
    TEncoding.UTF8);
  var Slot := LoadCampaign(SettingsFile);
  Assert.IsFalse(Slot.Exists, 'No campaign');
  Assert.AreEqual(0, Slot.Zone, 'Zone');
end;

initialization
  TDUnitX.RegisterTestFixture(TConfigVolumeTests);
  TDUnitX.RegisterTestFixture(TConfigCampaignTests);

end.
