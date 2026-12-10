{
  Menu - the main menu: moon drifting over a starfield (MenuPic.pas of
  2008) plus the menu state machine that lived as a stringly-typed
  if-forest inside WindowProc (moon.dpr 1211-1616).

  The 2008 machine keyed everything off MenuText[0] string literals and
  hit-tested the mouse against magic pixel bands (with a +16 mouse-Y
  offset thrown in for flavor). Here the screens are an enum, the items
  are records with typed actions, and the hit rectangles are computed
  from the same font metrics that draw the captions - what you see is
  what you click.

  The moon drifting left on a random diagonal is verbatim 2008; the
  moon itself is a spinning globe (Menu.Globe), the stars are drawn
  (Menu.Starfield), the logo sheds its own light (Menu.Logo). Entering
  a submenu dollies the sky in: nebula, stars and moon grow toward the
  frame center, each by its depth; leaving dollies it back. The
  campaign's two screens - a new campaign's name, the list of the zones
  reached - take the whole frame and leave the logo out. The titles
  that end the campaign rise into this sky (DrawSkyAs) and leave the Earth
  of level 1 in the moon's place (ShowEarth) till a game starts. The 2008 NDC
  geometry is converted once into 512x384 game units (1 NDC-x = 256
  units, 1 NDC-y = 192 units) and frozen as constants.

  The menu produces TMenuResult commands; it never touches the game -
  TMoonGame (Game.Moon) decides what starting a level means.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Menu;
{$I ..\Moon2D.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, Sdl2.Core, Render.Sprites,
  Sprites.Sets, Render.Font,
  Game.Config, Game.Space,
  Localization, Game.Version, Levels.Zones, Menu.Starfield, Menu.Globe,
  Menu.Logo, Render.Brush;

type
  EMenuError = class(Exception);

  // A level found on disk by the composition root (it owns the file
  // system); its title heads its zones in the campaign's list
  TLevelChoice = record
    FileName: string;
    Title: TLocalizedText; // re-read per language on every list build
  end;

  // What the click asked the game to do. mcNone covers both a miss and
  // a navigation click that the menu resolved internally.
  TMenuCommand = (mcNone, mcNewCampaign, mcPlayZone, mcBonusLevel, mcResume,
    mcToggleFullscreen, mcSetDifficulty, mcSetLanguage, mcSetMusicVolume,
    mcSetSoundVolume, mcQuit);

  TMenuResult = record
    Command: TMenuCommand;
    CampaignName: string; // meaningful for mcNewCampaign only
    Zone: Integer; // meaningful for mcPlayZone only
    Difficulty: TDifficulty;  // meaningful for mcSetDifficulty only
    Language: TLanguage;      // meaningful for mcSetLanguage only
    Volume: TVolume; // meaningful for mcSetMusicVolume and mcSetSoundVolume
  end;

  TMenuScreen = (msMain, msNewCampaign, msZones, msCredits, msQuitConfirm,
    msSound);

  // How the sky is shown: how much of the stars and of the nebula, 0..1,
  // and how far above its rest it stands, units at the near stars' depth
  TSkyView = record
    Stars: Single;
    Nebula: Single;
    Rise: Single;
  end;

  // Trailer frames: the live sky rig alone, with or without the logo.
  // Entered by the host's debug keys, left by any key or click - so
  // with DEBUGKEYS off nothing can enter one and the state stays skNone.
  TShowcaseKind = (skNone, skLogo, skSky);

  // Menu-internal item actions; navigation ones resolve inside the menu,
  // the rest surface as TMenuCommand.
  TItemAction = (iaSaves, iaNewCampaign, iaStartCampaign,
    iaPlayZone, iaBonusLevel, iaResume, iaFullscreen, iaDifficulty, iaCredits, iaAskQuit,
    iaBack, iaConfirmQuit, iaSound, iaMusicVolume, iaSoundVolume);

  TMenuItem = record
    Caption: string;
    Action: TItemAction;
  end;

  // A line of the list of zones: a level's title, then its zones
  TZoneLine = record
    Zone: Integer; // its number, from 1; 0 - the line of a level's title
    Text: string;
  end;

  // The sets the menu draws from, attached, not owned: the interface art,
  // the weapons' (the cursor), the levels' sky (the Earth; nil - the moon
  // stays in every menu)
  TMenuArt = record
    Ui: TSpriteSet;
    Weapon: TSpriteSet;
    Sky: TSpriteSet;
  end;

  // The drifting moon. Lives in the 2008 "sdvig" space (+-500 = one
  // half-screen) because the respawn thresholds are calibrated in it;
  // converted to units only at draw time.
  TMoonDrift = record
    DriftX, DriftY: Double;
    DeltaY: Double; // vertical drift per tick, random diagonal
    procedure Respawn;
    procedure Tick;
  end;

  TMoonMenu = class
  private
    FRenderer: PSdlRenderer;
    FSprites: TSpriteRenderer;
    FFont: TMoonFont;
    FCache: TSpriteCache; // color-keyed: cursor frames
    FSpriteSet: TSpriteSet; // attached, not owned; nil = folder era
    FSkyTexture: PSdlTexture;
    FSkySource: TSdlRect; // the part of the sky art the frame shows
    FGlobe: TMenuGlobe;
    // In the moon's place on the menu the titles end on; nil without the
    // sky's art
    FEarth: TMenuGlobe;
    FShowsEarth: Boolean;
    FLogo: TMenuLogo;
    FStarfield: TStarfield;
    FBrush: THudBrush;
    // The dolly: 0 = main menu, 1 = a submenu; Depth walks toward
    // DepthTarget one step per tick, Draw eases it
    FDepth: Single;
    FDepthTarget: Single;
    FMoon: TMoonDrift;
    FLevels: TArray<TLevelChoice>;
    FZones: TArray<TCampaignZone>;
    FCampaign: TCampaignSave; // display copy
    FPreviewFolder: string;
    // The snapshots shown so far, by zone, owned; nil - the zone has none
    FPreviews: TDictionary<Integer, PSdlTexture>;
    FZoneLines: TArray<TZoneLine>;
    FZoneSelected: Integer;
    FZoneScroll: Integer; // the first line shown
    // The name typed for a new campaign; Fresh - still the default one,
    // which the first key typed replaces
    FNameText: string;
    FNameFresh: Boolean;
    FTicks: Integer; // the caret's blink
    FScreen: TMenuScreen;
    FTitle: string;
    FItems: TArray<TMenuItem>;
    FMouseX, FMouseY: Integer;
    FHasActiveGame: Boolean;
    FBonusLevelOpen: Boolean;
    FDifficulty: TDifficulty; // display copy: the cells and the note follow it
    // Display copies as well, in cells
    FMusicVolume: TVolume;
    FSoundVolume: TVolume;
    // Owned flag textures per language; the yellow box marks FLanguage
    FFlagTextures: array [TLanguage] of PSdlTexture;
    FLanguage: TLanguage;
    FShowcase: TShowcaseKind;
    procedure SetHasActiveGame(AValue: Boolean);
    procedure SetBonusLevelOpen(AValue: Boolean);
    procedure SetLanguage(AValue: TLanguage);
    procedure SetCampaign(const AValue: TCampaignSave);
    function LoadTexture(const AFileName: string): PSdlTexture;
    procedure ShowScreen(AScreen: TMenuScreen);
    procedure AddItem(const ACaption: string; AAction: TItemAction);
    function ItemTop(AIndex: Integer): Double;
    function ItemWidth(const AItem: TMenuItem): Double;
    // One geometry for drawing AND hit-testing an item
    function ItemRect(AIndex: Integer): TSdlFRect;
    function HoveredIndex: Integer;
    // One geometry for drawing AND hit-testing a flag - what you see
    // is what you click, same principle as the caption rectangles
    function FlagRect(ALanguage: TLanguage): TSdlFRect;
    function TryHoveredFlag(out ALanguage: TLanguage): Boolean;
    function ExecuteItem(const AItem: TMenuItem): TMenuResult;
    function VolumeCellsLeft: Double;
    function TryHoveredVolumeCell(out ACell: Integer): Boolean;
    function SetVolume(AAction: TItemAction; AValue: TVolume): TMenuResult;
    function ClickVolume(AAction: TItemAction): TMenuResult;
    function ZoneCaption(AZone: Integer): string;
    procedure BuildZoneLines;
    function LineOfZone(AZone: Integer): Integer;
    procedure ShowZoneLine(AIndex: Integer);
    procedure ScrollZones(ALines: Integer);
    procedure SelectZone(AZone: Integer);
    function TryHoveredZoneLine(out AIndex: Integer): Boolean;
    function PreviewOf(AZone: Integer): PSdlTexture;
    function LoadPreview(AZone: Integer): PSdlTexture;
    procedure ForgetPreviews;
    procedure TypeNameLetter(ALetter: Char);
    procedure EraseNameLetter;
    function StartCampaign: TMenuResult;
    function PlayZone: TMenuResult;
    function DepthStep: Single;
    function DrawDepth(AAlpha: Double): Single;
    procedure DrawLogo(AAlpha: Double);
    procedure DrawShowcaseLogo(AAlpha: Double);
    procedure DrawItems;
    procedure DrawCells(AX, AY: Double; ACount, ALit: Integer);
    procedure DrawFlags;
    procedure DrawCredits;
    procedure DrawCenteredBig(const AText: string; AY: Double);
    procedure DrawCenteredSmall(const AText: string; AY: Double);
    procedure DrawNewCampaign;
    procedure DrawNameField;
    procedure DrawErasePlate;
    procedure DrawZones;
    procedure DrawZoneLines;
    procedure DrawPreview;
    procedure DrawCampaignNote(const ARect: TSdlFRect);
    procedure DrawDifficultyNote;
    procedure DrawCursor;
    procedure DrawVersion;
  public
    constructor Create(const ARenderer: PSdlRenderer;
      const ASprites: TSpriteRenderer; const AFont: TMoonFont;
      const ALevels: TArray<TLevelChoice>;
      const AZones: TArray<TCampaignZone>; const AArt: TMenuArt);
    destructor Destroy; override;

    procedure ShowMain;
    // The main screen with the sky at rest, undollied, and the Earth
    // setting out from the right edge in the moon's place, level across
    // the upper half; from her next coming she drifts as the moon does.
    // The moon stays without the sky's art
    procedure ShowEarth;
    // The moon back, entering as at the start
    procedure ShowMoon;
    procedure Tick;
    // Sky + stars + moon, no logo and no items: the story screen reuses
    // it as scenery - in 2008 the text was typed right over the live menu
    procedure DrawSky(AAlpha: Double);
    // The sky as AView has it; where it does not cover, the frame shows -
    // the caller clears it black
    procedure DrawSkyAs(AAlpha: Double; const AView: TSkyView);
    procedure Draw(AAlpha: Double);
    procedure MouseMove(AX, AY: Integer);
    // Left click at the last known mouse position.
    function Click: TMenuResult;
    // The wheel turned at the last known mouse position: over a volume
    // row, a cell per notch; on the list of zones, a line per notch
    function Wheel(ANotches: Integer): TMenuResult;
    // A key pressed while the menu is up and not taken by the host: Enter
    // and Backspace on the new campaign's screen, the arrows and Enter on
    // the list of zones
    function Key(AScancode: Integer): TMenuResult;
    // What a key typed: the letters of the new campaign's name
    procedure TextInput(const AText: string);
    // The menu takes letters now: the host keeps its own keys off them
    function TakesText: Boolean;
    // Escape pressed while the menu is up. True = the menu consumed it
    // (stepped back from a sub-screen); False = main screen, the caller
    // decides (resume the game or ignore).
    function HandleEscape: Boolean;
    // While a showcase is active the host must feed every key to
    // EndShowcase instead of running its own menu shortcuts.
    procedure ShowShowcase(AKind: TShowcaseKind);
    function ShowcaseActive: Boolean;
    procedure EndShowcase;

    property HasActiveGame: Boolean read FHasActiveGame
      write SetHasActiveGame;
    // Set by the host: the game was played to its end and the bonus level
    // is there to start - the main screen offers it
    property BonusLevelOpen: Boolean read FBonusLevelOpen
      write SetBonusLevelOpen;
    // Lent to the titles, which flare it over the world (Hud.Titles)
    property Logo: TMenuLogo read FLogo;
    property Difficulty: TDifficulty read FDifficulty write FDifficulty;
    // Set by the host whenever the slot changes, its zone among the ones
    // the levels hold: the main screen offers Continue only over a campaign
    property Campaign: TCampaignSave read FCampaign write SetCampaign;
    // Where the game writes the snapshots of the zones
    property PreviewFolder: string read FPreviewFolder write FPreviewFolder;
    property MusicVolume: TVolume read FMusicVolume write FMusicVolume;
    property SoundVolume: TVolume read FSoundVolume write FSoundVolume;
    // Set by the composition root AFTER it swapped the dictionary -
    // the setter rebuilds the current screen's captions through Tr
    property Language: TLanguage read FLanguage write SetLanguage;
  end;

const
  // The menu's own sky: all of it, at its rest
  RestingSky: TSkyView = (Stars: 1; Nebula: 1; Rise: 0);

implementation

uses
  System.Math, System.IOUtils, Sdl2.Image;

// Every caption a player reads lives in lang\*.json now (part 6): the
// S-keys moved to Localization, sites fetch them through Tr(). The
// archaeology notes (verbatim colons, hint deviations) moved with them.
resourcestring
  // Developer-facing, never localized
  SMenuTextureFailed = 'Cannot load menu texture "%s": %s';

const
  // 2008 drew the menu in GL normalized device coords over the whole
  // window; the conversion is the same one Render.Font froze. These
  // size the 2008 quads (moon, logo); positions and spans go by
  // the frame, which the wide screen will grow past the 2008 window.
  UnitsPerNdcX = 256.0; // 2.0 NDC = 512 game units
  UnitsPerNdcY = 192.0; // 2.0 NDC = 384 game units

  SkyFile = 'sky.png';           // 16:9 nebula, cropped to the frame
  // The art is stored brighter than it is shown: the shade is the live
  // tuning knob, and the stored pixels keep their dither
  SkyShade = 170;
  MoonMapFile = 'moonmap.png';   // 2048x1024 equirectangular surface
  // Level 1's Earth in sky.mset: day and city lights, 1024x512 each
  EarthMapName = 'earth';
  EarthNightMapName = 'earth-night';
  LogoFile = 'logo.png';         // 2:1, letters alone, transparent around

  // TMoonDrift passport, verbatim MoonTimer / LoadMoonTexture:
  MoonDriftSpeed = 1;        // drift units per tick, leftward
  MoonDriftLimit = 650;      // respawn X and the out-of-bounds edge
  MoonFirstEntryX = 500;     // the very first moon enters half-visible
  MoonRespawnYSpread = 350;  // DriftY = Random(350) - 175
  MoonDeltaYSteps = 40;      // DeltaY = (Random(40) - 20) / 50
  MoonDeltaYScale = 50;

  // The dolly into a submenu: how far each plane comes toward the eye
  // at full depth, near to far, and how many ticks the ride takes
  MoonZoom = 0.2;
  StarZoom = 0.2; // the near layer; farther layers take their share
  SkyZoom = 0.04;
  DollyTicks = 26; // 0.8 s

  // The rise: the near stars take all of it, farther ones their share of
  // the dolly (Menu.Starfield); the nebula as the farthest stars; the
  // globe less, so that it comes in from the right and not from above
  NebulaRiseShare = 0.4;
  GlobeRiseShare = 0.25;
  // The Earth's first way: from the right edge, level, her middle at
  // y 169 - over the lines of the titles
  EarthEntryDriftY = 60;

  // The globe is round and sized by the frame's height, so it keeps its
  // share of the picture when the frame grows wide. The 2008 quad was
  // 0.6 NDC on both axes - 153.6 x 115.2 units, a 4:3-stretched disc.
  MoonDiameter = 0.35 * FrameHeight; // 134.4
  // Drift space: +-500 "sdvig" = one half-screen on the respective axis
  MoonUnitsPerDriftX = UnitsPerNdcX / 500;
  MoonUnitsPerDriftY = UnitsPerNdcY / 500;

  // PutLogoTexture quad (-0.9, 1) .. (0, 0.4) in units:
  LogoLeft = 0.1 * UnitsPerNdcX;   // 25.6
  LogoTop = 0.0;
  LogoWidth = 0.9 * UnitsPerNdcX;  // 230.4
  LogoHeight = 0.6 * UnitsPerNdcY; // 115.2

  // Same 2:1 logo, half again larger and centered.
  ShowcaseLogoScale = 1.5;
  ShowcaseLogoWidth = ShowcaseLogoScale * LogoWidth;   // 345.6
  ShowcaseLogoHeight = ShowcaseLogoScale * LogoHeight; // 172.8

  // line2() rows step 12.5 units (the same 'row 12 = Y 150' anchor the
  // message board uses); its x argument steps one big glyph.
  BigRowStep = 12.5;
  // Items stand at the 2008 column 17: the gap to the logo then equals
  // the logo's own left margin. The hover hitbox follows this constant.
  ItemColumnX = 17 * BigGlyphWidth; // 282.9
  LogoCaptionX = 1 * BigGlyphWidth;
  LogoCaptionY = 28 * BigRowStep;    // line2(...,1,28)

  // Hovered caption is double-drawn with this offset - a faux bold.
  // 2008 signalled hover through the cursor sprite alone.
  HoverBoldOffset = 0.7;

  // The difficulty grade as a row of health cells - the instrument that
  // shows monster vitality in play, and vitality is what the grade sets.
  // Fonty glyphs keep their ink in pixels 4..22 of the 28-pixel cell;
  // the cells sit in that band, as tall as a capital.
  DifficultyGrades = Ord(High(TDifficulty)) + 1;
  DifficultyCellTop = 4 / FontCellPx * BigGlyphHeight;
  DifficultyCellSize = 18 / FontCellPx * BigGlyphHeight;
  DifficultyCellGap = 2.0;
  DifficultyCellsIndent = 0.5 * BigGlyphWidth; // air after the caption
  DifficultyCellsWidth = DifficultyGrades * DifficultyCellSize +
    (DifficultyGrades - 1) * DifficultyCellGap;
  // The glyph color of the fonty atlas
  MenuInkColor: TRgb = (R: 188; G: 255; B: 0);
  // The volume rows: a cell per step, as big as the difficulty's, all
  // the cells of both rows in one column
  VolumeCellsWidth = VolumeSteps * DifficultyCellSize +
    (VolumeSteps - 1) * DifficultyCellGap;

  // The language flags (part 6.2): top-right corner of the main screen,
  // rightmost = highest TLanguage id. Files follow LanguageIds - a
  // third language later is one PNG plus one enum entry.
  FlagFileFmt = 'flag_%s.png';   // 240x160 px art drawn into 30x20 units
  FlagWidth = 30.0;
  FlagHeight = 20.0;
  FlagGap = 8.0;                 // air between the two flags
  FlagMargin = 8.0;              // air to the right screen edge
  FlagTop = 8.0;
  // The active language wears a yellow box: a filled quad under the
  // flag showing this many units on every side
  FlagBorder = 2.0;
  FlagBoxRed = 255;
  FlagBoxGreen = 255;
  FlagBoxBlue = 0;
  // Deviation from 2008 (column 24, row 1): the title opens the item
  // column and sits centered on the flags, one top line for both
  TitleX = ItemColumnX;
  TitleY = FlagTop + (FlagHeight - SmallGlyphHeight) / 2; // 13.2
  // The version tag sits in the bottom-right corner, the one spot no
  // screen of the menu ever draws into
  VersionMargin = 6.0;

  // Cursor frames, same art the gameplay crosshair uses (target.pas):
  // 1 idle, 2 over an item, 4 over anything that quits (VidKursora).
  // Frame 3 (the wounded-target yellow) rides along unused here - the
  // menu has nothing half-dead to point at; gameplay employs it.
  CursorFrameFiles: array [1..4] of string =
    ('weapon\target.png', 'weapon\target1.png', 'weapon\target2.png',
     'weapon\target3.png');
  CursorIdleFrame = 1;
  CursorHoverFrame = 2;
  CursorQuitFrame = 4;
  // The crosshair art sits off-center in its bitmap; these are the
  // player-calibrated offsets of Hero (NumPad tuner, 2026-07-12)
  CursorOffsetX = 9;
  CursorOffsetY = 10;

  // The campaign's screens: a margin round the frame, the title in its
  // corner
  CampaignScreens = [msNewCampaign, msZones];
  CampaignMargin = 28.0;
  CampaignTitleY = 22.0;
  // The new campaign's, on the middle of the frame
  NewCampaignTitleY = 36.0;
  PilotNameY = 80.0;
  NameFieldTop = 93.0;
  NameFieldWidth = 184.0; // twelve big glyphs and air
  NameFieldHeight = 24.0;
  // The faint fill of a field: the name's, a snapshot's not taken yet
  FieldShade = 0.06;
  FreshNameAlpha = 128;
  CaretBlinkTicks = 16;
  CaretWidth = 1.5;
  PilotHintY = 124.0;
  CampaignStartY = 150.0;
  StartLevelY = 162.0;
  ErasePlateTop = 192.0;
  ErasePlateWidth = 300.0;
  ErasePlatePadding = 6.0;
  WarningColor: TRgb = (R: 255; G: 179; B: 71);
  CampaignButtonsY = 262.0;
  CampaignButtonsGap = 30.0; // from the middle to either button
  // The list of zones on the left, the snapshot of the one selected on the
  // right, 4:3 as the screen it was taken of
  ZoneListTop = 56.0;
  ZoneListWidth = 228.0; // a zone line in small glyphs, with room to spare
  ZoneListLines = 17;
  ZoneLineStep = 16.0;
  ZoneIndent = 6.0;
  LevelLineAlpha = 150;
  SelectedZoneShade = 0.22;
  PreviewLeft = 268.0;
  PreviewTop = ZoneListTop;
  PreviewWidth = 216.0;
  PreviewHeight = PreviewWidth * 3 / 4;
  PreviewCaptionY = PreviewTop + PreviewHeight + 8;
  PlayTop = PreviewCaptionY + 26;
  PlayFramePadding = 4.0;
  ZonesBackTop = 346.0;
  // The name and the zone under Continue, in the air before the next item
  CampaignNoteGap = 1.0;
  CampaignNoteFmt = '%s - %s';

// The largest centered window of the texture with the frame's
// proportions: the backdrop is cropped to the frame, never squeezed
function CoverSource(ATexture: PSdlTexture; AAspect: Single): TSdlRect;
var
  Width, Height: Integer;
begin
  SDL_QueryTexture(ATexture, nil, nil, @Width, @Height);
  Result.W := Width;
  Result.H := Height;
  if Width / Height > AAspect then
    Result.W := Round(Height * AAspect)
  else
    Result.H := Round(Width / AAspect);
  Result.X := (Width - Result.W) div 2;
  Result.Y := (Height - Result.H) div 2;
end;

// ---------------------------------------------------------------------------
// TMoonDrift - verbatim MoonTimer / LoadMoonTexture tail of MenuPic.pas
// ---------------------------------------------------------------------------

procedure TMoonDrift.Respawn;
begin
  DriftX := MoonDriftLimit; // just off the right edge
  DriftY := Random(MoonRespawnYSpread) - MoonRespawnYSpread div 2;
  DeltaY := (Random(MoonDeltaYSteps) - MoonDeltaYSteps div 2) /
    MoonDeltaYScale;
end;

procedure TMoonDrift.Tick;
begin
  DriftX := DriftX - MoonDriftSpeed;
  DriftY := DriftY + DeltaY;
  if (DriftY < -MoonDriftLimit) or (DriftY > MoonDriftLimit) or
     (DriftX < -MoonDriftLimit) then
    Respawn;
end;

// ---------------------------------------------------------------------------
// TMoonMenu
// ---------------------------------------------------------------------------

constructor TMoonMenu.Create(const ARenderer: PSdlRenderer;
  const ASprites: TSpriteRenderer; const AFont: TMoonFont;
  const ALevels: TArray<TLevelChoice>;
  const AZones: TArray<TCampaignZone>; const AArt: TMenuArt);
begin
  inherited Create;
  FSpriteSet := AArt.Ui;
  FRenderer := ARenderer;
  FSprites := ASprites;
  FFont := AFont;
  FLevels := ALevels;
  FZones := AZones;
  FCampaign := TGameConfig.Defaults.Campaign;

  FCache := TSpriteCache.Create(ARenderer);
  if AArt.Ui <> nil then
    FCache.AttachSpriteSet(AArt.Ui);
  if AArt.Weapon <> nil then
    FCache.AttachSpriteSet(AArt.Weapon);
  FPreviews := TDictionary<Integer, PSdlTexture>.Create;

  FSkyTexture := LoadTexture(SkyFile);
  // Shrunk from the art's own size: nearest-neighbor would sparkle
  SDL_SetTextureScaleMode(FSkyTexture, SdlScaleModeLinear);
  SDL_SetTextureColorMod(FSkyTexture, SkyShade, SkyShade, SkyShade);
  FSkySource := CoverSource(FSkyTexture, FrameWidth / FrameHeight);
  FGlobe := TMenuGlobe.Create(ARenderer, AArt.Ui, MoonBody(MoonMapFile));
  if AArt.Sky <> nil then
    FEarth := TMenuGlobe.Create(ARenderer, AArt.Sky,
      EarthBody(EarthMapName, EarthNightMapName));
  FLogo := TMenuLogo.Create(ARenderer, AArt.Ui, LogoFile);
  // Flags are plain rectangles - no transparency, the color-key
  // machinery stays out (the Union Jack navy would survive the
  // threshold anyway, but why even ask)
  for var Language := Low(TLanguage) to High(TLanguage) do
  begin
    FFlagTextures[Language] :=
      LoadTexture(Format(FlagFileFmt, [LanguageIds[Language]]));
    // Shrunk to the window: nearest-neighbor would saw the diagonals
    SDL_SetTextureScaleMode(FFlagTextures[Language], SdlScaleModeLinear);
  end;
  // The dictionary is already loaded by the composition root; the
  // yellow box must agree with it from the very first frame
  FLanguage := CurrentLanguage;

  FStarfield := TStarfield.Create(ARenderer, FrameWidth, FrameHeight);
  FBrush := THudBrush.Create(ARenderer);
  FMoon.Respawn;
  FMoon.DriftX := MoonFirstEntryX;

  ShowMain;
end;

destructor TMoonMenu.Destroy;
begin
  for var Language := Low(TLanguage) to High(TLanguage) do
    if Assigned(FFlagTextures[Language]) then
      SDL_DestroyTexture(FFlagTextures[Language]);
  FLogo.Free;
  FEarth.Free;
  FGlobe.Free;
  if Assigned(FSkyTexture) then
    SDL_DestroyTexture(FSkyTexture);
  FBrush.Free;
  FStarfield.Free;
  ForgetPreviews;
  FPreviews.Free;
  FCache.Free;
  inherited;
end;

// The art as stored: opaque art stays opaque, art with an alpha channel
// comes out alpha-blended - SDL sets the blend mode for it
function TMoonMenu.LoadTexture(const AFileName: string): PSdlTexture;
var
  Surface: PSdlSurface;
begin
  Surface := LoadImageSurface(FSpriteSet, AFileName);
  if Surface = nil then
    raise EMenuError.CreateFmt(SMenuTextureFailed,
      [AFileName, SdlErrorText]);
  try
    Result := SDL_CreateTextureFromSurface(FRenderer, Surface);
    if Result = nil then
      raise EMenuError.CreateFmt(SMenuTextureFailed,
        [AFileName, SdlErrorText]);
  finally
    SDL_FreeSurface(Surface);
  end;
end;

procedure TMoonMenu.SetHasActiveGame(AValue: Boolean);
begin
  if FHasActiveGame = AValue then
    Exit;
  FHasActiveGame := AValue;
  if FScreen = msMain then
    ShowMain; // the 'Продолжить игру' line appears/disappears
end;

procedure TMoonMenu.SetBonusLevelOpen(AValue: Boolean);
begin
  if FBonusLevelOpen = AValue then
    Exit;
  FBonusLevelOpen := AValue;
  if FScreen = msMain then
    ShowMain;
end;

procedure TMoonMenu.SetCampaign(const AValue: TCampaignSave);
begin
  FCampaign := AValue;
  if FScreen = msMain then
    ShowMain; // Continue appears with the first campaign
end;

procedure TMoonMenu.SetLanguage(AValue: TLanguage);
begin
  if FLanguage = AValue then
    Exit;
  FLanguage := AValue;
  // Every caption on every screen flows from Tr - rebuild whatever is
  // up. The composition root has already swapped the dictionary.
  ShowScreen(FScreen);
end;

procedure TMoonMenu.AddItem(const ACaption: string; AAction: TItemAction);
begin
  var Item := Default(TMenuItem);
  Item.Caption := ACaption;
  Item.Action := AAction;
  FItems := FItems + [Item];
end;

procedure TMoonMenu.ShowScreen(AScreen: TMenuScreen);
begin
  FScreen := AScreen;
  FItems := nil;
  if AScreen = msMain then
    FDepthTarget := 0
  else
    FDepthTarget := 1;
  case AScreen of
    msMain:
      begin
        FTitle := Tr(SMainTitle);
        if FHasActiveGame then
          AddItem(Tr(SResume), iaResume);
        if FCampaign.Exists then
          AddItem(Tr(SSaves), iaSaves);
        AddItem(Tr(SNewCampaign), iaNewCampaign);
        if FBonusLevelOpen then
          AddItem(Tr(SBonusLevel), iaBonusLevel);
        // Replaces the whole 2008 resolution submenu: the window is the
        // resolution now, this line (and Alt/Ctrl+Enter) is the only knob.
        // No on/off suffix - the screen itself shows which mode you are in.
        AddItem(Tr(SFullscreen), iaFullscreen);
        // The survivor of the 2008 'Опции' screen and its grade
        // submenu: a click cycles the grade in place, the cells show it
        AddItem(Tr(SDifficultyTitle), iaDifficulty);
        AddItem(Tr(SSound), iaSound);
        AddItem(Tr(SCredits), iaCredits);
        AddItem(Tr(SQuit), iaAskQuit);
      end;
    msNewCampaign:
      begin
        FTitle := Tr(SNewCampaign);
        AddItem(Tr(SStartCampaign), iaStartCampaign);
        AddItem(Tr(SBack), iaBack);
      end;
    msZones:
      begin
        FTitle := Tr(SCampaignTitle);
        BuildZoneLines;
        AddItem(Tr(SPlayZone), iaPlayZone);
        AddItem(Tr(SBack), iaBack);
      end;
    msCredits:
      begin
        FTitle := Tr(SCreditsTitle);
        AddItem(Tr(SCreditsDone), iaBack);
      end;
    msQuitConfirm:
      begin
        FTitle := Tr(SQuitTitle);
        AddItem(Tr(SYes), iaConfirmQuit);
        AddItem(Tr(SNo), iaBack);
      end;
    msSound:
      begin
        FTitle := Tr(SSound);
        AddItem(Tr(SMusicVolume), iaMusicVolume);
        AddItem(Tr(SSoundVolume), iaSoundVolume);
        AddItem(Tr(SBack), iaBack);
      end;
  end;
end;

procedure TMoonMenu.ShowMain;
begin
  ShowScreen(msMain);
end;

procedure TMoonMenu.ShowEarth;
begin
  ShowMain;
  FDepth := 0;
  if FEarth = nil then
    Exit;
  FShowsEarth := True;
  FMoon.DriftX := MoonDriftLimit;
  FMoon.DriftY := EarthEntryDriftY;
  FMoon.DeltaY := 0;
end;

procedure TMoonMenu.ShowMoon;
begin
  if not FShowsEarth then
    Exit;
  FShowsEarth := False;
  FMoon.Respawn;
  FMoon.DriftX := MoonFirstEntryX;
end;

// Verbatim vertical rhythm of 2008: item i (1-based) sat at big row
// 2 + i*2 - one caption, one row of air.
function TMoonMenu.ItemTop(AIndex: Integer): Double;
begin
  Result := (2 + (AIndex + 1) * 2) * BigRowStep;
end;

// Honest hit test: the rectangle IS the drawn caption. The 2008 bands
// (25-px rows plus a +16 mouse offset) landed half a row below the
// glyphs; that jank is a bug, not charm - deviation logged.
function TMoonMenu.HoveredIndex: Integer;
begin
  for var i := 0 to High(FItems) do
  begin
    var Rect := ItemRect(i);
    if (FMouseY >= Rect.Y) and (FMouseY < Rect.Y + Rect.H) and
       (FMouseX >= Rect.X) and (FMouseX < Rect.X + Rect.W) then
      Exit(i);
  end;
  Result := -1;
end;

// In the column on most screens; the campaign's lay their items out on
// the whole frame
function TMoonMenu.ItemRect(AIndex: Integer): TSdlFRect;
begin
  var Item := FItems[AIndex];
  Result.W := ItemWidth(Item);
  Result.H := BigGlyphHeight;
  Result.X := ItemColumnX;
  Result.Y := ItemTop(AIndex);
  case FScreen of
    msNewCampaign:
      begin
        Result.Y := CampaignButtonsY;
        if Item.Action = iaStartCampaign then
          Result.X := FrameWidth / 2 - CampaignButtonsGap - Result.W
        else
          Result.X := FrameWidth / 2 + CampaignButtonsGap;
      end;
    msZones:
      if Item.Action = iaPlayZone then
      begin
        Result.X := PreviewLeft;
        Result.Y := PlayTop;
      end
      else
      begin
        Result.X := FrameWidth - CampaignMargin - Result.W;
        Result.Y := ZonesBackTop;
      end;
  end;
end;

// The caption plus whatever rides after it
function TMoonMenu.ItemWidth(const AItem: TMenuItem): Double;
begin
  Result := FFont.BigTextWidth(AItem.Caption);
  case AItem.Action of
    iaDifficulty:
      Result := Result + DifficultyCellsIndent + DifficultyCellsWidth;
    iaMusicVolume, iaSoundVolume:
      Result := VolumeCellsLeft + VolumeCellsWidth - ItemColumnX;
  end;
end;

// After the longer caption of the two rows
function TMoonMenu.VolumeCellsLeft: Double;
begin
  var Widest: Double := 0;
  for var Item in FItems do
    if Item.Action in [iaMusicVolume, iaSoundVolume] then
      Widest := Max(Widest, FFont.BigTextWidth(Item.Caption));
  Result := ItemColumnX + Widest + DifficultyCellsIndent;
end;

// The cell under the mouse, 1-based; a gap belongs to the cell on its
// left, so the row has no dead spots
function TMoonMenu.TryHoveredVolumeCell(out ACell: Integer): Boolean;
begin
  var Offset: Double := FMouseX - VolumeCellsLeft;
  Result := (Offset >= 0) and (Offset < VolumeCellsWidth);
  if not Result then
    Exit;
  ACell := Trunc(Offset / (DifficultyCellSize + DifficultyCellGap)) + 1;
  if ACell > VolumeSteps then
    ACell := VolumeSteps;
end;

function TMoonMenu.FlagRect(ALanguage: TLanguage): TSdlFRect;
begin
  // Rightmost slot belongs to the highest language id; earlier ids
  // stack leftward, one flag plus one gap per slot
  var SlotsFromRight := Ord(High(TLanguage)) - Ord(ALanguage);
  Result.X := FrameWidth - FlagMargin - FlagWidth
    - SlotsFromRight * (FlagWidth + FlagGap);
  Result.Y := FlagTop;
  Result.W := FlagWidth;
  Result.H := FlagHeight;
end;

// The flags live on the main screen only - sub-screens keep the mouse
// for their own items.
function TMoonMenu.TryHoveredFlag(out ALanguage: TLanguage): Boolean;
begin
  Result := False;
  if FScreen <> msMain then
    Exit;
  for var Language := Low(TLanguage) to High(TLanguage) do
  begin
    var Rect := FlagRect(Language);
    if (FMouseX >= Rect.X) and (FMouseX < Rect.X + Rect.W) and
       (FMouseY >= Rect.Y) and (FMouseY < Rect.Y + Rect.H) then
    begin
      ALanguage := Language;
      Exit(True);
    end;
  end;
end;

procedure TMoonMenu.MouseMove(AX, AY: Integer);
begin
  FMouseX := AX;
  FMouseY := AY;
end;

// A click on a cell lights the row up to it; a click on the last lit
// cell puts it out, which is how the first one reaches silence
function ClickedVolume(ACurrent: TVolume; ACell: Integer): TVolume;
begin
  if ACell = ACurrent then
    Result := ACell - 1
  else
    Result := ACell;
end;

function TMoonMenu.SetVolume(AAction: TItemAction;
  AValue: TVolume): TMenuResult;
begin
  Result := Default(TMenuResult);
  Result.Volume := AValue;
  if AAction = iaMusicVolume then
  begin
    FMusicVolume := AValue;
    Result.Command := mcSetMusicVolume;
  end
  else
  begin
    FSoundVolume := AValue;
    Result.Command := mcSetSoundVolume;
  end;
end;

// A click on the caption does nothing: only the cells hold a value
function TMoonMenu.ClickVolume(AAction: TItemAction): TMenuResult;
var
  Cell: Integer;
begin
  Result := Default(TMenuResult);
  if not TryHoveredVolumeCell(Cell) then
    Exit;
  var Current := FSoundVolume;
  if AAction = iaMusicVolume then
    Current := FMusicVolume;
  Result := SetVolume(AAction, ClickedVolume(Current, Cell));
end;

function TMoonMenu.Wheel(ANotches: Integer): TMenuResult;
begin
  Result := Default(TMenuResult);
  if FShowcase <> skNone then
    Exit;
  if FScreen = msZones then
  begin
    ScrollZones(-ANotches);
    Exit;
  end;
  var Index := HoveredIndex;
  if Index < 0 then
    Exit;
  var Action := FItems[Index].Action;
  if not (Action in [iaMusicVolume, iaSoundVolume]) then
    Exit;
  var Current: Integer := FSoundVolume;
  if Action = iaMusicVolume then
    Current := FMusicVolume;
  var Turned: Integer := EnsureRange(Current + ANotches, 0, VolumeSteps);
  if Turned <> Current then
    Result := SetVolume(Action, Turned);
end;

// Wild wraps around to normal
function NextDifficulty(AValue: TDifficulty): TDifficulty;
begin
  if AValue = High(TDifficulty) then
    Result := Low(TDifficulty)
  else
    Result := Succ(AValue);
end;

function TMoonMenu.ExecuteItem(const AItem: TMenuItem): TMenuResult;
begin
  Result := Default(TMenuResult);
  case AItem.Action of
    iaSaves:
      begin
        ForgetPreviews;
        ShowScreen(msZones);
        SelectZone(FCampaign.Zone);
      end;
    iaNewCampaign:
      begin
        FNameText := DefaultCampaignName;
        FNameFresh := True;
        ShowScreen(msNewCampaign);
      end;
    iaStartCampaign:
      Result := StartCampaign;
    iaPlayZone:
      Result := PlayZone;
    iaBonusLevel:
      Result.Command := mcBonusLevel;
    iaResume:
      Result.Command := mcResume;
    iaFullscreen:
      Result.Command := mcToggleFullscreen;
    iaDifficulty:
      begin
        FDifficulty := NextDifficulty(FDifficulty);
        Result.Command := mcSetDifficulty;
        Result.Difficulty := FDifficulty;
      end;
    iaCredits:
      ShowScreen(msCredits);
    iaAskQuit:
      ShowScreen(msQuitConfirm);
    iaBack:
      ShowMain;
    iaConfirmQuit:
      Result.Command := mcQuit;
    iaSound:
      ShowScreen(msSound);
    iaMusicVolume, iaSoundVolume:
      Result := ClickVolume(AItem.Action);
  end;
end;

function TMoonMenu.Click: TMenuResult;
var
  Flag: TLanguage;
begin
  Result := Default(TMenuResult);
  if FShowcase <> skNone then
  begin
    FShowcase := skNone;
    Exit;
  end;
  if TryHoveredFlag(Flag) then
  begin
    // The menu only REPORTS the wish: FLanguage follows through the
    // property after the composition root swaps the dictionary -
    // captions must rebuild on the new words, not the old ones.
    // Clicking the language already active is a polite no-op.
    if Flag <> FLanguage then
    begin
      Result.Command := mcSetLanguage;
      Result.Language := Flag;
    end;
    Exit;
  end;
  var Line: Integer;
  if (FScreen = msZones) and TryHoveredZoneLine(Line) then
  begin
    SelectZone(FZoneLines[Line].Zone);
    Exit;
  end;
  var Index := HoveredIndex;
  if Index >= 0 then
    Result := ExecuteItem(FItems[Index]);
end;

function TMoonMenu.Key(AScancode: Integer): TMenuResult;
begin
  Result := Default(TMenuResult);
  if FShowcase <> skNone then
    Exit;
  case FScreen of
    msNewCampaign:
      case AScancode of
        SdlScancodeReturn, SdlScancodeKpEnter:
          Result := StartCampaign;
        SdlScancodeBackspace:
          EraseNameLetter;
      end;
    msZones:
      case AScancode of
        SdlScancodeUp:
          SelectZone(FZoneSelected - 1);
        SdlScancodeDown:
          SelectZone(FZoneSelected + 1);
        SdlScancodeReturn, SdlScancodeKpEnter:
          Result := PlayZone;
      end;
  end;
end;

procedure TMoonMenu.TextInput(const AText: string);
begin
  if not TakesText then
    Exit;
  for var Letter in AText do
    TypeNameLetter(Letter);
end;

function TMoonMenu.TakesText: Boolean;
begin
  Result := (FScreen = msNewCampaign) and (FShowcase = skNone);
end;

procedure TMoonMenu.TypeNameLetter(ALetter: Char);
begin
  if not HasGlyph(ALetter) then
    Exit;
  if FNameFresh then
  begin
    FNameText := '';
    FNameFresh := False;
  end;
  if Length(FNameText) < MaxCampaignNameLength then
    FNameText := FNameText + ALetter;
end;

procedure TMoonMenu.EraseNameLetter;
begin
  if FNameFresh then
  begin
    FNameText := '';
    FNameFresh := False;
    Exit;
  end;
  Delete(FNameText, Length(FNameText), 1);
end;

function TMoonMenu.StartCampaign: TMenuResult;
begin
  Result := Default(TMenuResult);
  Result.Command := mcNewCampaign;
  Result.CampaignName := CampaignNameOf(FNameText);
end;

function TMoonMenu.PlayZone: TMenuResult;
begin
  Result := Default(TMenuResult);
  Result.Command := mcPlayZone;
  Result.Zone := FZoneSelected;
end;

function TMoonMenu.ZoneCaption(AZone: Integer): string;
begin
  Result := Format('%d. %s', [AZone, FZones[AZone - 1].Def.Title.Current]);
end;

// Only the zones reached, and nothing of the ones ahead: neither a row
// nor a count, or the false ending of level 2 would show for what it is
procedure TMoonMenu.BuildZoneLines;
var
  Line: TZoneLine;
begin
  FZoneLines := nil;
  FZoneScroll := 0;
  var LevelShown := -1;
  for var Zone := 1 to FCampaign.Zone do
  begin
    var Level := FZones[Zone - 1].Level;
    if Level <> LevelShown then
    begin
      Line.Zone := 0;
      Line.Text := FLevels[Level].Title.Current;
      FZoneLines := FZoneLines + [Line];
      LevelShown := Level;
    end;
    Line.Zone := Zone;
    Line.Text := ZoneCaption(Zone);
    FZoneLines := FZoneLines + [Line];
  end;
end;

function TMoonMenu.LineOfZone(AZone: Integer): Integer;
begin
  for var i := 0 to High(FZoneLines) do
    if FZoneLines[i].Zone = AZone then
      Exit(i);
  Result := -1;
end;

procedure TMoonMenu.ShowZoneLine(AIndex: Integer);
begin
  if AIndex < FZoneScroll then
    FZoneScroll := AIndex
  else if AIndex >= FZoneScroll + ZoneListLines then
    FZoneScroll := AIndex - ZoneListLines + 1;
end;

procedure TMoonMenu.ScrollZones(ALines: Integer);
begin
  FZoneScroll := EnsureRange(FZoneScroll + ALines, 0,
    Max(0, Length(FZoneLines) - ZoneListLines));
end;

// The first zone of a level brings its title into sight with it
procedure TMoonMenu.SelectZone(AZone: Integer);
begin
  if (AZone < 1) or (AZone > FCampaign.Zone) then
    Exit;
  FZoneSelected := AZone;
  var Line := LineOfZone(AZone);
  ShowZoneLine(Line);
  if FZoneLines[Line - 1].Zone = 0 then
    ShowZoneLine(Line - 1);
end;

function TMoonMenu.TryHoveredZoneLine(out AIndex: Integer): Boolean;
begin
  var Offset: Double := FMouseY - ZoneListTop;
  Result := (Offset >= 0) and (FMouseX >= CampaignMargin) and
    (FMouseX < CampaignMargin + ZoneListWidth);
  if not Result then
    Exit;
  var Shown: Integer := Trunc(Offset / ZoneLineStep);
  AIndex := FZoneScroll + Shown;
  Result := (Shown < ZoneListLines) and (AIndex < Length(FZoneLines)) and
    (FZoneLines[AIndex].Zone > 0);
end;

// nil while the zone has no snapshot; a file is read once till the
// snapshots are forgotten
function TMoonMenu.PreviewOf(AZone: Integer): PSdlTexture;
begin
  if FPreviews.TryGetValue(AZone, Result) then
    Exit;
  Result := LoadPreview(AZone);
  FPreviews.Add(AZone, Result);
end;

function TMoonMenu.LoadPreview(AZone: Integer): PSdlTexture;
begin
  Result := nil;
  var FileName := TPath.Combine(FPreviewFolder,
    Format(ZonePreviewFileFmt, [AZone]));
  if (FPreviewFolder = '') or not FileExists(FileName) then
    Exit;
  var Surface := IMG_Load_RW(SDL_RWFromFile(PAnsiChar(SdlText(FileName)),
    'rb'), 1);
  if Surface = nil then
    Exit;
  try
    Result := SDL_CreateTextureFromSurface(FRenderer, Surface);
  finally
    SDL_FreeSurface(Surface);
  end;
  if Result <> nil then
    SDL_SetTextureScaleMode(Result, SdlScaleModeLinear);
end;

// The game may have taken a zone again since they were read
procedure TMoonMenu.ForgetPreviews;
begin
  for var Preview in FPreviews.Values do
    if Preview <> nil then
      SDL_DestroyTexture(Preview);
  FPreviews.Clear;
end;

function TMoonMenu.HandleEscape: Boolean;
begin
  if FShowcase <> skNone then
  begin
    FShowcase := skNone;
    Exit(True);
  end;
  Result := FScreen <> msMain;
  if Result then
    ShowMain;
end;

procedure TMoonMenu.ShowShowcase(AKind: TShowcaseKind);
begin
  FShowcase := AKind;
end;

function TMoonMenu.ShowcaseActive: Boolean;
begin
  Result := FShowcase <> skNone;
end;

procedure TMoonMenu.EndShowcase;
begin
  FShowcase := skNone;
end;

procedure TMoonMenu.Tick;
begin
  // MoonTimer + StarsTimer of 2008, fused: one heartbeat for the sky
  FMoon.Tick;
  if FShowsEarth then
    FEarth.Tick
  else
    FGlobe.Tick;
  FStarfield.Tick;
  FLogo.Tick;
  Inc(FTicks);
  FDepth := FDepth + DepthStep;
end;

// Toward the target, one tick's worth, never past it
function TMoonMenu.DepthStep: Single;
begin
  Result := FDepthTarget - FDepth;
  if Abs(Result) > 1 / DollyTicks then
    Result := Sign(Result) / DollyTicks;
end;

// The depth of the frame being drawn: the walk interpolated, then eased
// so the ride starts and stops softly
function TMoonMenu.DrawDepth(AAlpha: Double): Single;
begin
  var Linear := FDepth + DepthStep * AAlpha;
  Result := Linear * Linear * (3 - 2 * Linear);
end;

procedure TMoonMenu.DrawSky(AAlpha: Double);
begin
  DrawSkyAs(AAlpha, RestingSky);
end;

procedure TMoonMenu.DrawSkyAs(AAlpha: Double; const AView: TSkyView);
var
  Dest: TSdlFRect;
begin
  var Depth := DrawDepth(AAlpha);

  // Sky fills the frame edge to edge (PutSkyTexture quad -1..1); the
  // dolly grows the quad past the edges, the renderer clips it. A nebula
  // coming in is added, dimmed, over what the frame holds - over the black
  // the same as a fainter one, over a frame still going dark no hole in it
  var Zoom := 1 + SkyZoom * Depth;
  Dest.W := FrameWidth * Zoom;
  Dest.H := FrameHeight * Zoom;
  Dest.X := (FrameWidth - Dest.W) / 2;
  Dest.Y := (FrameHeight - Dest.H) / 2 - AView.Rise * NebulaRiseShare;
  if AView.Nebula >= 1 then
    SDL_RenderCopyF(FRenderer, FSkyTexture, @FSkySource, @Dest)
  else if AView.Nebula > 0 then
  begin
    var Shade: Byte := Round(SkyShade * AView.Nebula);
    var BlendMode: Integer;
    SDL_GetTextureBlendMode(FSkyTexture, @BlendMode);
    SDL_SetTextureBlendMode(FSkyTexture, SdlBlendModeAdd);
    SDL_SetTextureColorMod(FSkyTexture, Shade, Shade, Shade);
    SDL_RenderCopyF(FRenderer, FSkyTexture, @FSkySource, @Dest);
    SDL_SetTextureColorMod(FSkyTexture, SkyShade, SkyShade, SkyShade);
    SDL_SetTextureBlendMode(FSkyTexture, BlendMode);
  end;

  FStarfield.Draw(AAlpha, 1 + StarZoom * Depth, AView.Stars, AView.Rise);

  // The moon slides MoonDriftSpeed per tick; the interpolation must use
  // the same constant or the two would silently disagree. Its drift
  // grows with the zoom too: a closer moon crosses the frame faster.
  Zoom := 1 + MoonZoom * Depth;
  var DriftX := FMoon.DriftX - MoonDriftSpeed * AAlpha;
  var DriftY := FMoon.DriftY + FMoon.DeltaY * AAlpha;
  var CenterX := FrameWidth / 2 + DriftX * MoonUnitsPerDriftX * Zoom;
  var CenterY := FrameHeight / 2 - DriftY * MoonUnitsPerDriftY * Zoom -
    AView.Rise * GlobeRiseShare;
  var Diameter := MoonDiameter * Zoom;
  Dest.X := CenterX - Diameter / 2;
  Dest.Y := CenterY - Diameter / 2;
  Dest.W := Diameter;
  Dest.H := Diameter;
  if FShowsEarth then
    FEarth.Draw(Dest)
  else
    FGlobe.Draw(Dest);
end;

// The logo greets fresh visitors; over a running game the menu keeps
// the scenery but drops the marquee sign (LogoView of 2008). The story
// screen never shows it - text and logo shared no frame in the original.
procedure TMoonMenu.DrawLogo(AAlpha: Double);
var
  Dest: TSdlFRect;
begin
  Dest.X := LogoLeft;
  Dest.Y := LogoTop;
  Dest.W := LogoWidth;
  Dest.H := LogoHeight;
  FLogo.Draw(Dest, AAlpha);
  FFont.DrawBig(Tr(SLogoCaption), LogoCaptionX, LogoCaptionY);
end;

procedure TMoonMenu.DrawItems;
begin
  // The campaign's screens draw their titles their own way
  if not (FScreen in CampaignScreens) then
    FFont.DrawSmall(FTitle, TitleX, TitleY);

  var Hovered := HoveredIndex;
  for var i := 0 to High(FItems) do
  begin
    var Rect := ItemRect(i);
    FFont.DrawBig(FItems[i].Caption, Rect.X, Rect.Y);
    case FItems[i].Action of
      iaSaves:
        DrawCampaignNote(Rect);
      iaPlayZone:
        begin
          FBrush.BeginDraw;
          FBrush.Frame(Rect.X - PlayFramePadding, Rect.Y - PlayFramePadding,
            Rect.W + 2 * PlayFramePadding, Rect.H + 2 * PlayFramePadding,
            MenuInkColor, 1);
          FBrush.EndDraw;
        end;
      iaDifficulty:
        DrawCells(ItemColumnX + FFont.BigTextWidth(FItems[i].Caption) +
          DifficultyCellsIndent, ItemTop(i), DifficultyGrades,
          Ord(FDifficulty) + 1);
      iaMusicVolume:
        DrawCells(VolumeCellsLeft, ItemTop(i), VolumeSteps, FMusicVolume);
      iaSoundVolume:
        DrawCells(VolumeCellsLeft, ItemTop(i), VolumeSteps, FSoundVolume);
    end;
    // Faux bold on hover: the same caption a hair to the right fattens
    // every stroke (2008 signalled hover only through the cursor)
    if i = Hovered then
      FFont.DrawBig(FItems[i].Caption, Rect.X + HoverBoldOffset, Rect.Y);
  end;
end;

// The name and the zone reached; past the frame's edge, the zone alone
procedure TMoonMenu.DrawCampaignNote(const ARect: TSdlFRect);
begin
  var Zone := FZones[FCampaign.Zone - 1].Def.Title.Current;
  var Note := Format(CampaignNoteFmt, [FCampaign.Name, Zone]);
  if ARect.X + FFont.SmallTextWidth(Note) > FrameWidth - VersionMargin then
    Note := Zone;
  FFont.DrawSmall(Note, ARect.X, ARect.Y + ARect.H + CampaignNoteGap);
end;

procedure TMoonMenu.DrawCenteredBig(const AText: string; AY: Double);
begin
  FFont.DrawBig(AText, (FrameWidth - FFont.BigTextWidth(AText)) / 2, AY);
end;

procedure TMoonMenu.DrawCenteredSmall(const AText: string; AY: Double);
begin
  FFont.DrawSmall(AText, (FrameWidth - FFont.SmallTextWidth(AText)) / 2, AY);
end;

procedure TMoonMenu.DrawNewCampaign;
begin
  DrawCenteredBig(FTitle, NewCampaignTitleY);
  DrawCenteredSmall(Tr(SPilotName), PilotNameY);
  DrawNameField;
  DrawCenteredSmall(Tr(SPilotNameHint), PilotHintY);
  DrawCenteredSmall(Tr(SCampaignStart), CampaignStartY);
  DrawCenteredBig(FLevels[0].Title.Current, StartLevelY);
  if FCampaign.Exists then
    DrawErasePlate;
end;

// The default name stands dim till a key replaces it; the caret blinks
// after the name typed
procedure TMoonMenu.DrawNameField;
begin
  var Left := (FrameWidth - NameFieldWidth) / 2;
  var TextWidth := FFont.BigTextWidth(FNameText);
  var TextX := (FrameWidth - TextWidth) / 2;
  var TextY := NameFieldTop + (NameFieldHeight - BigGlyphHeight) / 2;
  var CaretShown := not FNameFresh and (FTicks div CaretBlinkTicks mod 2 = 0);

  FBrush.BeginDraw;
  FBrush.Fill(Left, NameFieldTop, NameFieldWidth, NameFieldHeight,
    MenuInkColor, FieldShade);
  FBrush.Frame(Left, NameFieldTop, NameFieldWidth, NameFieldHeight,
    MenuInkColor, 1);
  if CaretShown then
    FBrush.Fill(TextX + TextWidth + 1, TextY, CaretWidth, BigGlyphHeight,
      MenuInkColor, 1);
  FBrush.EndDraw;

  var Alpha: UInt8 := 255;
  if FNameFresh then
    Alpha := FreshNameAlpha;
  FFont.DrawBig(FNameText, TextX, TextY, Alpha);
end;

// Whole words to a line, ALetters at most - the small glyphs all step alike
function WrapWords(const AText: string; ALetters: Integer): TArray<string>;
begin
  Result := nil;
  var Line := '';
  for var Piece in AText.Split([' ']) do
  begin
    if (Line <> '') and (Length(Line) + 1 + Length(Piece) > ALetters) then
    begin
      Result := Result + [Line];
      Line := '';
    end;
    if Line <> '' then
      Line := Line + ' ';
    Line := Line + Piece;
  end;
  if Line <> '' then
    Result := Result + [Line];
end;

// Over a campaign that a new one will erase: whose it is and how far it got
procedure TMoonMenu.DrawErasePlate;
begin
  var Text := Format(Tr(SCampaignErasesFmt), [FCampaign.Name,
    FZones[FCampaign.Zone - 1].Def.Title.Current]);
  var Lines := WrapWords(Text,
    Trunc((ErasePlateWidth - 2 * ErasePlatePadding) / SmallAdvance));
  var Height := Length(Lines) * SmallLineStep + 2 * ErasePlatePadding;

  FBrush.BeginDraw;
  FBrush.Frame((FrameWidth - ErasePlateWidth) / 2, ErasePlateTop,
    ErasePlateWidth, Height, WarningColor, 1);
  FBrush.EndDraw;

  for var i := 0 to High(Lines) do
    DrawCenteredSmall(Lines[i],
      ErasePlateTop + ErasePlatePadding + i * SmallLineStep);
end;

procedure TMoonMenu.DrawZones;
begin
  FFont.DrawBig(FTitle, CampaignMargin, CampaignTitleY);
  FFont.DrawSmall(FCampaign.Name,
    FrameWidth - CampaignMargin - FFont.SmallTextWidth(FCampaign.Name),
    CampaignTitleY + (BigGlyphHeight - SmallGlyphHeight) / 2);
  DrawZoneLines;
  DrawPreview;
  FFont.DrawSmall(ZoneCaption(FZoneSelected), PreviewLeft, PreviewCaptionY);
end;

procedure TMoonMenu.DrawZoneLines;
var
  Hovered: Integer;
begin
  if not TryHoveredZoneLine(Hovered) then
    Hovered := -1;
  var Shown := Min(Length(FZoneLines) - FZoneScroll, ZoneListLines);
  for var i := 0 to Shown - 1 do
  begin
    var Index := FZoneScroll + i;
    var Line := FZoneLines[Index];
    var Top := ZoneListTop + i * ZoneLineStep;
    var TextY := Top + (ZoneLineStep - SmallGlyphHeight) / 2;
    if Line.Zone = 0 then
    begin
      FFont.DrawSmall(Line.Text, CampaignMargin, TextY, LevelLineAlpha);
      Continue;
    end;
    if Line.Zone = FZoneSelected then
    begin
      FBrush.BeginDraw;
      FBrush.Fill(CampaignMargin, Top, ZoneListWidth, ZoneLineStep,
        MenuInkColor, SelectedZoneShade);
      FBrush.EndDraw;
    end;
    FFont.DrawSmall(Line.Text, CampaignMargin + ZoneIndent, TextY);
    if Index = Hovered then
      FFont.DrawSmall(Line.Text, CampaignMargin + ZoneIndent +
        HoverBoldOffset, TextY);
  end;
end;

// The snapshot in a frame of the menu's ink; a faint field where the zone
// has none yet
procedure TMoonMenu.DrawPreview;
var
  Dest: TSdlFRect;
begin
  Dest.X := PreviewLeft;
  Dest.Y := PreviewTop;
  Dest.W := PreviewWidth;
  Dest.H := PreviewHeight;
  var Preview := PreviewOf(FZoneSelected);
  if Preview <> nil then
    SDL_RenderCopyF(FRenderer, Preview, nil, @Dest);

  FBrush.BeginDraw;
  if Preview = nil then
    FBrush.Fill(Dest.X, Dest.Y, Dest.W, Dest.H, MenuInkColor, FieldShade);
  FBrush.Frame(Dest.X - 1, Dest.Y - 1, Dest.W + 2, Dest.H + 2,
    MenuInkColor, 1);
  FBrush.EndDraw;
end;

// The cells fill from the left: normal lights one cell of the
// difficulty, wild all of them
procedure TMoonMenu.DrawCells(AX, AY: Double; ACount, ALit: Integer);
begin
  var RowY := AY + DifficultyCellTop;
  FBrush.BeginDraw;
  for var i := 0 to ACount - 1 do
  begin
    var CellX := AX + i * (DifficultyCellSize + DifficultyCellGap);
    if i < ALit then
      FBrush.FullCell(CellX, RowY, DifficultyCellSize, DifficultyCellSize,
        MenuInkColor, 1)
    else
      FBrush.EmptyCell(CellX, RowY, DifficultyCellSize, DifficultyCellSize,
        MenuInkColor, 1);
  end;
  FBrush.EndDraw;
end;

// The 2008 rows: two big lines, then the small ones every other row
procedure TMoonMenu.DrawCredits;
begin
  FFont.DrawBig(Tr(SCreditsLine1), 1 * BigGlyphWidth, 8 * BigRowStep);
  FFont.DrawBig(Tr(SCreditsLine2), 10 * BigGlyphWidth, 10 * BigRowStep);
  FFont.DrawSmall(Tr(SCreditsLine3), 3 * LegacyColumnWidth,
    16 * SmallLineStep);
  FFont.DrawSmall(Tr(SCreditsLine4), 3 * LegacyColumnWidth,
    18 * SmallLineStep);
  FFont.DrawSmall(Tr(SCreditsLine5), 3 * LegacyColumnWidth,
    20 * SmallLineStep);
end;

function DifficultyNote(AValue: TDifficulty): string;
begin
  case AValue of
    dfHard: Result := Tr(SDiffHard);
    dfWild: Result := Tr(SDiffWild);
  else
    Result := Tr(SDiffNormal);
  end;
end;

// While the cursor rests on Difficulty, the slot of a would-be next item
// names the grade; over a running game a second line says when it bites
procedure TMoonMenu.DrawDifficultyNote;
begin
  var Hovered := HoveredIndex;
  if (Hovered < 0) or (FItems[Hovered].Action <> iaDifficulty) then
    Exit;
  var NoteY := ItemTop(Length(FItems));
  FFont.DrawSmall(DifficultyNote(FDifficulty), ItemColumnX, NoteY);
  if FHasActiveGame then
    FFont.DrawSmall(Tr(SDiffHintLive), ItemColumnX, NoteY + SmallLineStep);
end;

procedure TMoonMenu.DrawFlags;
begin
  // The yellow box first: a filled quad under the active flag,
  // FlagBorder units of it showing on every side
  var Box := FlagRect(FLanguage);
  Box.X := Box.X - FlagBorder;
  Box.Y := Box.Y - FlagBorder;
  Box.W := Box.W + 2 * FlagBorder;
  Box.H := Box.H + 2 * FlagBorder;
  SDL_SetRenderDrawColor(FRenderer, FlagBoxRed, FlagBoxGreen,
    FlagBoxBlue, 255);
  SDL_RenderFillRectF(FRenderer, @Box);

  for var Language := Low(TLanguage) to High(TLanguage) do
  begin
    var Dest := FlagRect(Language);
    SDL_RenderCopyF(FRenderer, FFlagTextures[Language], nil, @Dest);
  end;
end;

procedure TMoonMenu.DrawVersion;
begin
  var Text := 'v' + GameVersion;
  FFont.DrawSmall(Text,
    FrameWidth - FFont.SmallTextWidth(Text) - VersionMargin,
    FrameHeight - SmallLineStep - VersionMargin);
end;

procedure TMoonMenu.DrawCursor;
var
  FlagUnderCursor: TLanguage;
begin
  var Frame := CursorIdleFrame;
  var Hovered := HoveredIndex;
  var ZoneLine: Integer;
  if Hovered >= 0 then
    if FItems[Hovered].Action in [iaAskQuit, iaConfirmQuit] then
      Frame := CursorQuitFrame // the red frame warns: this door leads out
    else
      Frame := CursorHoverFrame
  else if TryHoveredFlag(FlagUnderCursor) then
    Frame := CursorHoverFrame // flags are clickable, the cursor agrees
  else if (FScreen = msZones) and TryHoveredZoneLine(ZoneLine) then
    Frame := CursorHoverFrame;

  FSprites.DrawRotated(FCache.Get(CursorFrameFiles[Frame]),
    FMouseX + CursorOffsetX, FMouseY + CursorOffsetY, 0, False);
end;

// No caption line, unlike DrawLogo: the trailer adds its own titles.
procedure TMoonMenu.DrawShowcaseLogo(AAlpha: Double);
var
  Dest: TSdlFRect;
begin
  Dest.W := ShowcaseLogoWidth;
  Dest.H := ShowcaseLogoHeight;
  Dest.X := (FrameWidth - Dest.W) / 2;
  Dest.Y := (FrameHeight - Dest.H) / 2;
  FLogo.Draw(Dest, AAlpha);
end;

procedure TMoonMenu.Draw(AAlpha: Double);
begin
  DrawSky(AAlpha);
  // Showcase frames draw no items, flags or cursor
  if FShowcase <> skNone then
  begin
    if FShowcase = skLogo then
      DrawShowcaseLogo(AAlpha);
    Exit;
  end;
  var OnCampaign := FScreen in CampaignScreens;
  if not FHasActiveGame and not OnCampaign then
    DrawLogo(AAlpha);
  case FScreen of
    msCredits:
      DrawCredits;
    msNewCampaign:
      DrawNewCampaign;
    msZones:
      DrawZones;
  end;
  DrawItems;
  DrawDifficultyNote;
  if FScreen = msMain then
    DrawFlags;
  DrawVersion;
  DrawCursor;
end;

end.
