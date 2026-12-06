{
  Levels.Zones - the zones of the campaign: the "zones" section of level
  JSON. A zone names a part of a level and where the hero comes into it;
  what a straight run would have brought him there with - the weapon in
  his hands, the track that plays, the charge of the form - is read off the
  level, never written per zone. The JSON shape is spelled out at TZoneDef.

  The zones are read apart from the level (ReadLevelZones): the menu
  lists every level's zones before any level is built.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Levels.Zones;
{$I ..\Moon2D.inc}

interface

uses
  System.SysUtils, Game.Config, Localization, Monsters.Defs, Levels.Defs;

type
  EZoneError = class(Exception);

  // How the hero comes into a zone: zsWalk - through the door of its
  // screen; the rest are the stages of the Ram's fight on that screen as a
  // death there brings them back - the fight from its start, past the
  // bunker, aboard the barge
  TZoneStage = (zsWalk, zsRam, zsPastBunker, zsAboard);

  // JSON: {"title": "Лунный призыв", "titleEn": "Lunar call", "screen": 13,
  // "stage": "pastBunker"}; no "stage" - zsWalk
  TZoneDef = record
    Title: TLocalizedText;
    Screen: Integer; // 1-based, as the level counts
    Stage: TZoneStage;
  end;

  // A zone in the list of every level's zones, in their order; its number
  // is its place in the list, from 1
  TCampaignZone = record
    Level: Integer; // into the levels found, from 0
    Def: TZoneDef;
  end;

const
  ZoneStageIds: array [TZoneStage] of string = ('', 'ram', 'pastBunker',
    'aboard');
  // The file of the snapshot of the zone numbered N: the game writes it as
  // the hero comes into the zone, the menu shows it
  ZonePreviewFileFmt = 'zone%.2d.png';

// The zones of the level file, in file order; none for a file with no
// "zones". Raises EZoneError on a zone the level cannot hold, and on one
// that comes no later than the zone before it.
function ReadLevelZones(const AFileName: string): TArray<TZoneDef>;

// The monster id of the last weapon pickup placed before AScreen on
// ADifficulty - the gun a straight run comes in with; '' - the start
// weapon. The last is on the latest screen, there the latest in the file.
function ZoneWeapon(const AEntities: TArray<TEntityPlacement>;
  AScreen: Integer; ADifficulty: TDifficulty;
  const AMonsters: TMonsterRegistry): string;

// The track a straight run hears coming into AScreen: the level's own, then
// the changes of every screen before it in their order - a screen's
// triggers first, then its events, whatever they wait for
function ZoneMusic(const ALevel: TLevel; AScreen: Integer;
  ADifficulty: TDifficulty): string;

// The charge of the form the events of the screens before AScreen give,
// whatever they wait for: a straight run passes every one of them
function ZoneEnergy(const ALevel: TLevel; AScreen: Integer): Integer;

implementation

uses
  System.Generics.Collections, System.IOUtils, System.JSON, Levels.Events;

resourcestring
  SZoneFileUnreadable = 'Level file "%s": invalid JSON';
  SZoneUntitled = 'Level file "%s": zone %d has no title';
  SZoneBadScreen = 'Level file "%s": zone %d enters screen %d of %d';
  SZoneBadStage = 'Level file "%s": zone %d has the unknown stage "%s"';
  SZoneBadItem = 'Level file "%s": zone %d is not an object';
  SZoneBackwards = 'Level file "%s": zone %d comes no later than the one before';

function ParseZoneStage(const AFileName: string; ANumber: Integer;
  const AId: string): TZoneStage;
begin
  for var Stage := Low(TZoneStage) to High(TZoneStage) do
    if AId = ZoneStageIds[Stage] then
      Exit(Stage);
  raise EZoneError.CreateFmt(SZoneBadStage, [AFileName, ANumber, AId]);
end;

// ANumber - the zone's place in its level, from 1
function ParseZone(const AObj: TJSONObject; const AFileName: string;
  ANumber, AScreenCount: Integer): TZoneDef;
begin
  if AObj.GetValue<string>('title', '') = '' then
    raise EZoneError.CreateFmt(SZoneUntitled, [AFileName, ANumber]);
  Result.Title := ReadLocalizedText(AObj, 'title');
  Result.Screen := AObj.GetValue<Integer>('screen', 0);
  if (Result.Screen < 1) or (Result.Screen > AScreenCount) then
    raise EZoneError.CreateFmt(SZoneBadScreen,
      [AFileName, ANumber, Result.Screen, AScreenCount]);
  Result.Stage := ParseZoneStage(AFileName, ANumber,
    AObj.GetValue<string>('stage', ''));
end;

function ComesAfter(const AZone, ABefore: TZoneDef): Boolean;
begin
  if AZone.Screen <> ABefore.Screen then
    Exit(AZone.Screen > ABefore.Screen);
  Result := AZone.Stage > ABefore.Stage;
end;

function ReadLevelZones(const AFileName: string): TArray<TZoneDef>;
begin
  Result := [];
  var RootValue := TJSONObject.ParseJSONValue(
    TFile.ReadAllText(AFileName, TEncoding.UTF8));
  if not (RootValue is TJSONObject) then
  begin
    RootValue.Free;
    raise EZoneError.CreateFmt(SZoneFileUnreadable, [AFileName]);
  end;
  var Root := TJSONObject(RootValue);
  try
    var Zones := Root.GetValue<TJSONArray>('zones', nil);
    if Zones = nil then
      Exit;
    var ScreenCount := Root.GetValue<TJSONArray>('tiles.screens').Count;
    for var i := 0 to Zones.Count - 1 do
    begin
      if not (Zones.Items[i] is TJSONObject) then
        raise EZoneError.CreateFmt(SZoneBadItem, [AFileName, i + 1]);
      var Zone := ParseZone(TJSONObject(Zones.Items[i]), AFileName, i + 1,
        ScreenCount);
      if (i > 0) and not ComesAfter(Zone, Result[i - 1]) then
        raise EZoneError.CreateFmt(SZoneBackwards, [AFileName, i + 1]);
      Result := Result + [Zone];
    end;
  finally
    Root.Free;
  end;
end;

function IsWeaponPickup(const AMonsterId: string;
  const AMonsters: TMonsterRegistry): Boolean;
var
  Def: TMonsterDef;
begin
  Result := AMonsters.TryFind(AMonsterId, Def) and
    (Def.PickupEffect.Kind = peGiveWeapon);
end;

function ZoneWeapon(const AEntities: TArray<TEntityPlacement>;
  AScreen: Integer; ADifficulty: TDifficulty;
  const AMonsters: TMonsterRegistry): string;
begin
  Result := '';
  var LastScreen := 0;
  for var Entity in AEntities do
  begin
    if (Entity.Screen >= AScreen) or (Entity.Screen < LastScreen) or
      not (ADifficulty in Entity.Grades) then
      Continue;
    if not IsWeaponPickup(Entity.MonsterId, AMonsters) then
      Continue;
    Result := Entity.MonsterId;
    LastScreen := Entity.Screen;
  end;
end;

// ATrack - what played before the event; the result - what plays after it
function MusicAfterEvent(const AEvent: TLevelEvent;
  const ATrack: string): string;
begin
  Result := ATrack;
  for var Action in AEvent.Actions do
    if Action.Kind = eaMusic then
      Result := Action.FileName;
end;

// ATrack - what played before AScreen; the result - what plays after it
function MusicAfterScreen(const ALevel: TLevel; AScreen: Integer;
  ADifficulty: TDifficulty; const ATrack: string): string;
begin
  Result := ATrack;
  for var Entity in ALevel.Entities do
    if (Entity.Screen = AScreen) and (ADifficulty in Entity.Grades) and
      (Entity.Triggers.ChangeMusic <> '') then
      Result := Entity.Triggers.ChangeMusic;
  for var Trigger in ALevel.ScreenTriggers do
    if (Trigger.Screen = AScreen) and (ADifficulty in Trigger.Grades) and
      (Trigger.Triggers.ChangeMusic <> '') then
      Result := Trigger.Triggers.ChangeMusic;
  for var Event in ALevel.Events do
    if Event.Screen = AScreen then
      Result := MusicAfterEvent(Event, Result);
end;

function ZoneMusic(const ALevel: TLevel; AScreen: Integer;
  ADifficulty: TDifficulty): string;
begin
  Result := ALevel.Music;
  for var Screen := 1 to AScreen - 1 do
    Result := MusicAfterScreen(ALevel, Screen, ADifficulty, Result);
end;

function EventEnergy(const AEvent: TLevelEvent): Integer;
begin
  Result := 0;
  for var Action in AEvent.Actions do
    if Action.Kind = eaEnergy then
      Inc(Result, Action.Amount);
end;

function ZoneEnergy(const ALevel: TLevel; AScreen: Integer): Integer;
begin
  Result := 0;
  for var Event in ALevel.Events do
    if Event.Screen < AScreen then
      Inc(Result, EventEnergy(Event));
end;

end.
