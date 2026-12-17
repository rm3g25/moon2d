{
  Localization - the language dictionaries (part 6).

  Every string a PLAYER reads lives in lang\<id>.json (en, ru), one flat
  key-value object per language. The keys below are protocol vocabulary:
  the constants keep the S-names of the resourcestrings they replaced,
  so a call site reads exactly as before, only wrapped in Tr().

  Loading philosophy is TSoundBank's: strict on arrival. LoadLanguage
  validates the file against the full key roster and dies loudly at
  startup on the first missing key - a typo in a dictionary must never
  survive until the boss fight. Extra keys are ignored (a file may
  already carry entries for a future chapter).

  What does NOT live here: developer-facing error messages (asset
  loaders, SDL failures). Those stay English resourcestrings in their
  units - they surface in crash boxes and logs, must stay greppable,
  and can fire before any dictionary exists.

  The Russian values are the 2008 originals, verbatim where the
  archaeology says so; per-key notes sit at the key constants because
  JSON has no comments.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Localization;
{$I ..\Moon2D.inc}

interface

uses
  System.SysUtils, System.JSON, Game.Config;

type
  ELocalizationError = class(Exception);

  // One piece of CONTENT text (level titles, intro stories, screen
  // messages, monster texts) in every language - as opposed to the UI
  // strings keyed below, which live in lang\*.json. The base JSON field
  // is Russian (the 2008 mother tongue); siblings carry a language
  // suffix ('titleEn') - the monsters.json convention. A missing
  // sibling falls back to the base at parse time, so Current never
  // returns a hole.
  TLocalizedText = record
    Values: array [TLanguage] of string;
    // The value for the language of the active dictionary
    function Current: string;
  end;

const
  // --- In-game texts (composition root / HUD / cinematics) ---
  SFellIntoPit = 'fellIntoPit';
  // The end at the stars and the last screen (finale-flight.md): the two
  // phrases, then the author - his line matches the LinkedIn profile name
  // and stays Latin in both languages - with its note
  SEndingMission = 'endingMission';
  SEndingReturn = 'endingReturn';
  SEndingAuthor = 'endingAuthor';
  SEndingAuthorNote = 'endingAuthorNote';
  SEndingMenu = 'endingMenu';
  SHitByBullet = 'hitByBullet';
  SHurtByMonster = 'hurtByMonster';
  SHurtByBlast = 'hurtByBlast';
  SStreakBigTen = 'streakBigTen';
  SStreakSmallTen = 'streakSmallTen';
  SStreakBigInvincible = 'streakBigInvincible';
  SStreakSmallInvincible = 'streakSmallInvincible';
  SStreakBigWarGod = 'streakBigWarGod';
  SStreakSmallWarGod = 'streakSmallWarGod';
  SPressAnyKey = 'pressAnyKey';
  SEvolution = 'evolution';
  SIceForm = 'iceForm';
  SIceFormPerk = 'iceFormPerk';
  SMoonForm = 'moonForm';
  SMoonFormPerk = 'moonFormPerk';
  // 2008 tick-20 wave said 'регенерировало' - typo unified in ru,
  // deviation logged (part 3)
  SIceRegen = 'iceRegen';
  SBonusHealth = 'bonusHealth';
  SBonusFireRain = 'bonusFireRain';
  SBonusAura = 'bonusAura';
  SBonusExplosion = 'bonusExplosion';
  SBonusAwardFmt = 'bonusAwardFmt';
  SBrokeThrough = 'brokeThrough';
  // An act of the gravel trial cleared, with the points it pays
  SWaveClearedFmt = 'waveClearedFmt';
  SBonusHudHint = 'bonusHudHint';
  // A reward held while the hero is near death, named again
  SBonusWaitsFmt = 'bonusWaitsFmt';
  // A reward spent as a life at the hero's last breath
  SBonusSavedFmt = 'bonusSavedFmt';
  // The header over the comm terminal: the channel speaks until a voice
  // has a name
  STerminalHeader = 'terminalHeader';
  // The header over the story before a level - a narrator, not a radio
  SBriefingHeader = 'briefingHeader';
  // The Ram's air fight: the hint typed at its first window, and the word
  // under the hull's bar while no part of the hull is hot
  SStrikeWhatGlows = 'strikeWhatGlows';
  SHullArmour = 'hullArmour';

  // --- Menu texts ---
  SMainTitle = 'mainTitle';
  SSaves = 'saves';
  SNewCampaign = 'newCampaign';
  SResume = 'resume';
  SFullscreen = 'fullscreen';
  SCredits = 'credits';
  SQuit = 'quit';
  SBack = 'back';
  // The campaign's two screens: the new campaign's, its field for the
  // name and the plate over a campaign it will erase (%s - the name, %s -
  // the zone reached); the list of the zones reached
  SPilotName = 'pilotName';
  SPilotNameHint = 'pilotNameHint';
  SCampaignStart = 'campaignStart';
  SStartCampaign = 'startCampaign';
  SCampaignErasesFmt = 'campaignErasesFmt';
  SCampaignTitle = 'campaignTitle';
  SPlayZone = 'playZone';
  // A zone reached for the first time, its number saved
  SProgressSaved = 'progressSaved';
  // The item of the main screen once the game has been played to its end,
  // and the word at the last door of the level it starts
  SBonusLevel = 'bonusLevel';
  SBonusLevelDone = 'bonusLevelDone';
  SDifficultyTitle = 'difficultyTitle';
  // The item of the main screen and the title of the screen it opens
  SSound = 'sound';
  SMusicVolume = 'musicVolume';
  SSoundVolume = 'soundVolume';
  SDiffNormal = 'diffNormal';
  SDiffHard = 'diffHard';
  SDiffWild = 'diffWild';
  // 2008 promised the change 'on the next screen' because its monsters
  // were reborn per screen - ours live per level (deviation)
  SDiffHintLive = 'diffHintLive';
  SCreditsTitle = 'creditsTitle';
  SCreditsDone = 'creditsDone';
  SQuitTitle = 'quitTitle';
  SYes = 'yes';
  SNo = 'no';
  SLogoCaption = 'logoCaption';
  // The credits block. Lines 2 and 3 keep the 2008 wording; line 4
  // spells the co-author 'Фриз'/'Friz' the way he does now, not the
  // 2008 'Фризе'
  SCreditsLine1 = 'creditsLine1';
  SCreditsLine2 = 'creditsLine2';
  SCreditsLine3 = 'creditsLine3';
  SCreditsLine4 = 'creditsLine4';
  SCreditsLine5 = 'creditsLine5';

// Reads lang\<id>.json for ALanguage, validates it against the full
// key roster and replaces the active dictionary. Raises
// ELocalizationError on a missing file, broken JSON or missing keys -
// a language file is a game asset, not a preference.
procedure LoadLanguage(ALanguage: TLanguage);

// The active dictionary lookup. Raises on an unknown key or when no
// dictionary is loaded - both are programming errors, not user input.
function Tr(const AKey: string): string;

// The language of the active dictionary - whoever shows a language
// indicator (the menu flags) asks here instead of carrying a copy
// through constructors. lgEnglish before the first LoadLanguage,
// but nothing that draws text can exist that early anyway.
function CurrentLanguage: TLanguage;

// The single reader of localized content fields (the
// TryReadDifficultyValue pattern: one reader, many callers): fills
// every language from AKey plus its suffixed siblings ('title' +
// 'titleEn'). Absent base field -> ADefault; absent sibling -> base.
function ReadLocalizedText(const AObj: TJSONObject; const AKey: string;
  const ADefault: string = ''): TLocalizedText;

// The same text in every language - for fallbacks born outside JSON
// (a file name standing in for a missing title).
function MakeLocalizedText(const AText: string): TLocalizedText;

implementation

uses
  System.IOUtils, System.Generics.Collections;

resourcestring
  // Developer-facing, never localized (see the unit header)
  SLangFileNotFound = 'Language file not found: %s';
  SLangParseFailed = 'Language file "%s": not a valid JSON object';
  SLangValueNotString = 'Language file "%s": value of "%s" is not a string';
  SLangMissingKeys = 'Language file "%s" is missing keys: %s';
  SLangNotLoaded = 'Tr("%s") called before LoadLanguage';
  SLangUnknownKey = 'Text key "%s" is not in the roster of "%s"';

const
  LangFilePattern = 'lang\%s.json';

  // JSON content-field suffix per language; '' = the base field.
  // Internal to ReadLocalizedText - the rest of the world speaks
  // TLocalizedText, not suffixes.
  LanguageFieldSuffixes: array [TLanguage] of string = ('En', '');

  // The full roster every dictionary must cover. Self-assembled from
  // the key constants above - there is no second hand-written list
  // (the PreloadSounds pattern).
  AllTextKeys: TArray<string> = [
    SFellIntoPit, SEndingMission, SEndingReturn, SEndingAuthor,
    SEndingAuthorNote, SEndingMenu, SHitByBullet, SHurtByMonster,
    SHurtByBlast,
    SStreakBigTen, SStreakSmallTen, SStreakBigInvincible,
    SStreakSmallInvincible, SStreakBigWarGod, SStreakSmallWarGod,
    SPressAnyKey, SEvolution, SIceForm, SIceFormPerk, SMoonForm,
    SMoonFormPerk, SIceRegen,
    SBonusHealth, SBonusFireRain, SBonusAura, SBonusExplosion,
    SBonusAwardFmt, SBrokeThrough, SWaveClearedFmt, SBonusHudHint,
    SBonusWaitsFmt, STerminalHeader,
    SBonusSavedFmt, SBriefingHeader, SStrikeWhatGlows, SHullArmour,
    SMainTitle, SSaves, SNewCampaign, SResume, SFullscreen,
    SCredits, SQuit, SBack, SPilotName, SPilotNameHint, SCampaignStart,
    SStartCampaign, SCampaignErasesFmt, SCampaignTitle, SPlayZone,
    SProgressSaved, SBonusLevel, SBonusLevelDone,
    SDifficultyTitle, SSound, SMusicVolume, SSoundVolume,
    SDiffNormal, SDiffHard, SDiffWild, SDiffHintLive,
    SCreditsTitle, SCreditsDone, SQuitTitle, SYes, SNo, SLogoCaption,
    SCreditsLine1, SCreditsLine2, SCreditsLine3, SCreditsLine4,
    SCreditsLine5];

var
  Texts: TDictionary<string, string>;
  TextsFileName: string; // for the unknown-key error message only
  ActiveLanguage: TLanguage = lgEnglish;

function ParseLanguageFile(
  const AFileName: string): TDictionary<string, string>;
begin
  if not FileExists(AFileName) then
    raise ELocalizationError.CreateFmt(SLangFileNotFound, [AFileName]);

  var RootValue := TJSONObject.ParseJSONValue(
    TFile.ReadAllText(AFileName, TEncoding.UTF8));
  if not (RootValue is TJSONObject) then
  begin
    RootValue.Free; // nil-safe: broken JSON and a non-object root land here
    raise ELocalizationError.CreateFmt(SLangParseFailed, [AFileName]);
  end;

  var Root := TJSONObject(RootValue);
  try
    Result := TDictionary<string, string>.Create;
    try
      for var Pair in Root do
      begin
        // Strict on arrival: a nested object or a bare number would
        // otherwise degrade to '' and show as silent blank text in-game
        if not (Pair.JsonValue is TJSONString) then
          raise ELocalizationError.CreateFmt(SLangValueNotString,
            [AFileName, Pair.JsonString.Value]);
        Result.AddOrSetValue(Pair.JsonString.Value, Pair.JsonValue.Value);
      end;
    except
      Result.Free;
      raise;
    end;
  finally
    Root.Free;
  end;
end;

// Returns a comma-joined list of roster keys absent from ALoaded;
// '' = the dictionary is complete.
function MissingKeyList(ALoaded: TDictionary<string, string>): string;
begin
  Result := '';
  for var Key in AllTextKeys do
    if not ALoaded.ContainsKey(Key) then
    begin
      if Result <> '' then
        Result := Result + ', ';
      Result := Result + Key;
    end;
end;

procedure LoadLanguage(ALanguage: TLanguage);
var
  FileName: string;
  Loaded: TDictionary<string, string>;
begin
  FileName := Format(LangFilePattern, [LanguageIds[ALanguage]]);
  Loaded := ParseLanguageFile(FileName);

  var Missing := MissingKeyList(Loaded);
  if Missing <> '' then
  begin
    Loaded.Free;
    raise ELocalizationError.CreateFmt(SLangMissingKeys,
      [FileName, Missing]);
  end;

  Texts.Free;
  Texts := Loaded;
  TextsFileName := FileName;
  ActiveLanguage := ALanguage;
end;

function Tr(const AKey: string): string;
begin
  if Texts = nil then
    raise ELocalizationError.CreateFmt(SLangNotLoaded, [AKey]);
  if not Texts.TryGetValue(AKey, Result) then
    raise ELocalizationError.CreateFmt(SLangUnknownKey,
      [AKey, TextsFileName]);
end;

function CurrentLanguage: TLanguage;
begin
  Result := ActiveLanguage;
end;

function TLocalizedText.Current: string;
begin
  Result := Values[ActiveLanguage];
end;

function ReadLocalizedText(const AObj: TJSONObject; const AKey: string;
  const ADefault: string): TLocalizedText;
begin
  // The empty suffix of the base language re-reads AKey itself - one
  // loop covers everyone
  var Base := AObj.GetValue<string>(AKey, ADefault);
  for var Language := Low(TLanguage) to High(TLanguage) do
    Result.Values[Language] :=
      AObj.GetValue<string>(AKey + LanguageFieldSuffixes[Language], Base);
end;

function MakeLocalizedText(const AText: string): TLocalizedText;
begin
  for var Language := Low(TLanguage) to High(TLanguage) do
    Result.Values[Language] := AText;
end;

initialization
  // Empty on purpose: the language allows a finalization section only
  // in a unit that has an initialization section.

finalization
  Texts.Free;

end.
