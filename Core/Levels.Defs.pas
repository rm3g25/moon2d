{
  Levels.Defs - level data loaded from level JSON (output of
  convert_level.py, which folds the 2008 six-file format into one).

  A level is: a tile grid (screens of 16x12 cells), a tile palette
  (BMP names), background changes, free-form objects over the backdrop
  (art of any shape, no collision), pads - platforms apart from the grid
  (Levels.Pads), some of them flying round a carousel
  (Levels.Carousels) - and dynamic objects living beside them
  (Levels.Dynamics), the hero's respawn points, music, and entity
  placements with
  optional per-placement overrides (speed, lives, shooting) and triggers
  (location titles, music changes) - faithfully carrying over the
  component system the 2008 .mon format invented by accident.

  The collision grid has three letters: '0' is air, '1' a wall, '2' a deck,
  a cell that holds the hero from above only. A run of decks in a row is
  loaded as one pad with no picture, so a deck plays by the rules of pads.

  The grid is the level file's, but a row of it may be erased for a while
  (EraseRow): the road of the chase that runs out is air from then on,
  and a pad stands in for what is left of it. A restore (RestoreRows)
  gives every erased row back as the file has it.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Levels.Defs;
{$I ..\Moon2D.inc}

interface

uses
  System.SysUtils, System.Classes, System.Types, System.IOUtils,
  System.Generics.Collections, System.JSON, Game.Config,
  Localization, Levels.Events, Levels.Scenes, Levels.Tint, Levels.Dynamics,
  Levels.Pads, Levels.Carousels, Levels.FarPlane, Levels.Titles;

const
  EmptyTile = 0; // grid value 0 = nothing; N >= 1 -> TilePalette[N - 1]
  CollisionAir = '0';
  CollisionSolid = '1';
  CollisionDeck = '2';

type
  ELevelError = class(Exception);

  TEntityOverrides = record
    HasDirection: Boolean;
    Direction: Integer;
    HasSpeed: Boolean;
    Speed: Integer;
    HasLives: Boolean;
    Lives: Integer;
    HasCanShoot: Boolean;
    CanShoot: Boolean;
    HasFireOffset: Boolean;
    FireOffset: Integer;
  end;

  // A level number that may differ per difficulty grade. In JSON either
  // a plain number (one value for all grades) or an object keyed by the
  // config protocol ids:
  //   "gravelBoss": 15
  //   "gravelBoss": {"normal": 15, "hard": 25, "wild": 40}
  // Grades missing from the object inherit the "normal" value. Levels
  // load once and difficulty changes on restart, so all three values
  // are parsed up front and the game picks its grade at use time.
  TDifficultyValue = record
    Values: array [TDifficulty] of Integer;
    class function Uniform(AValue: Integer): TDifficultyValue; static;
    function ForGrade(AGrade: TDifficulty): Integer;
  end;

  // The wave the gravel trial ends in, an act after its gravels: Count
  // bodies of MonsterId, by difficulty, no more than Alive of them alive at
  // once. JSON, beside "gravelBoss":
  //   "finale": {"monster": "betoner",
  //              "count": {"normal": 10, "hard": 15, "wild": 20}, "alive": 3}
  TTrialFinale = record
    MonsterId: string;
    Count: TDifficultyValue;
    Alive: Integer;
  end;

  TEntityTriggers = record
    // The three player-facing texts are localized content (part 6.3):
    // base JSON field = Russian, 'En' sibling = English, absent
    // sibling falls back to the base (see Localization)
    BigMessage: TLocalizedText;   // location title; '' = none
    SmallMessage: TLocalizedText; // minor caption; '' = none
    HintText: TLocalizedText;     // one-shot hint ('_string:' of .mon)
    ChangeMusic: string;  // music file to switch to; '' = none
    // Hero reposition on screen entry (vertical transitions in tunnels).
    HasHeroX: Boolean;
    HeroX: Integer;
    HasHeroY: Boolean;
    HeroY: Integer;
    // The gravel trial: the value is the gravels of one act, per
    // difficulty
    HasGravelBoss: Boolean;
    GravelBatch: TDifficultyValue;
    // The trial ends in a wave; needs the trial
    HasFinale: Boolean;
    Finale: TTrialFinale;
  end;

  TEntityPlacement = record
    MonsterId: string;
    Screen: Integer;    // 1-based, as the 2008 format counted
    X: Integer;         // sprite-grid coordinates within the screen
    Y: Integer;
    SpriteList: string; // .mns file
    // Which difficulty grades this entity exists on (Doom skill-flag
    // idiom). JSON: "difficulty": ["hard", "wild"]; absent = all.
    // A per-grade POSITION is two entities with disjoint grade sets.
    Grades: TDifficultyGrades;
    Overrides: TEntityOverrides;
    Triggers: TEntityTriggers;
    // Names the placement for the level's events ("allDead" waits for
    // every body carrying the tag). JSON: "tag": "labGuard"; '' = none.
    Tag: string;
    // The rigs it wears, by name, in the order they are hung
    // (Levels.Rigs): their parts hang on the monster by its tag, counted
    // from the top-left corner of its cell. JSON: "rig": ["tekPlatform"].
    Rigs: TArray<string>;
    // The pad it sits on, by tag, in place of a cell: it stands in the
    // middle of the deck as the pad starts out, the deck under its feet.
    // JSON: "seat": "s08-ride-01", with no x or y; '' = none. The level
    // puts SeatLeft and SeatFeet, in screen units, and the cell nearest
    // to them in X and Y.
    Seat: string;
    SeatLeft: Double;
    SeatFeet: Double;
    // Units the body stands right of its cell, below 0 left of it: a
    // thing between two cells - the moon stone on a column two cells
    // wide. JSON: "shiftX", 0 by default; not with a seat.
    ShiftX: Integer;
  end;

  // Triggers of a screen that no body on it carries. JSON:
  //   {"screen": 9, "difficulty": ["hard"], "triggers": {...}}
  // "difficulty" absent = all grades; "triggers" as an entity's.
  TScreenTrigger = record
    Screen: Integer; // 1-based, as the placements count
    Grades: TDifficultyGrades;
    Triggers: TEntityTriggers;
  end;

  TBackgroundChange = record
    FromScreen: Integer;
    Image: string;
    Tint: TColorTint;
  end;

  // Free-form art over the backdrop: a picture of any shape at any point
  // of one screen. No collision - the grid alone decides where the hero
  // stands, so a ship on the floor is scenery the floor tiles hold up.
  TLevelObject = record
    Sprite: string; // in <assetsDir>-objects.mset
    Screen: Integer; // 1-based, as the placements count
    // Top-left corner and width in screen units; the height follows the
    // art's aspect, so a picture is never stretched
    X: Integer;
    Y: Integer;
    Width: Integer;
    Tint: TColorTint;
    // Names the object for the dynamic objects hung on it: "tag": "ship";
    // '' = none. One picture drawn on several screens carries the same
    // tag on each.
    Tag: string;
    // Lies on the road of a chase: "belt": true. It slides left as the
    // road runs and comes in again on the right, wrapped round the width
    // of the screen - the pictures of a belt cover the width whole.
    Belt: Boolean;
  end;

  // Where a pit and death return the hero on a screen: a cell, counted
  // as an entity's is - columns and rows from 1, the feet on the bottom
  // line of the row; put there, the hero drops to the floor below.
  // Coming through the door he is not moved to it: he walks in where he
  // walks in, and the point waits for his fall or his death. A screen
  // without one keeps the way of 2008 - back to where he came in.
  // JSON: "respawns": [{"screen": 17, "x": 4, "y": 11}].
  TRespawnPoint = record
    Screen: Integer; // 1-based
    X, Y: Integer;
  end;

  // The part of every screen a level is played in where that is narrower
  // than the screen: its sides in game units. The door of 2008 and the
  // way in stand at them; what keeps the hero and the rest between them
  // is the collision of the cells outside. No room - the whole screen.
  // JSON: "room": {"left": 3, "right": 13}, cells from the screen's left.
  TLevelRoom = record
    Left: Integer;
    Right: Integer;
  end;

  // The gun in the hero's hands from the level's start, as a pickup
  // would give it
  THeroGun = record
    Given: Boolean;
    WeaponType: Integer;
    FireCooldown: Integer;
    BulletSpeed: Integer;
    BulletGravity: Integer;
  end;

  // A hero in art of the level's own: the set holds his frames
  // (sequences walk, death, henshin), his arm and guns (frames) and his
  // shot (bullet, bullet2..8). No set - the game's own hero, and nothing
  // else here is read. JSON: "hero": {"set": "bonuslevel",
  // "shoulder": [20, 9], "sink": 0, "muzzleReach": 12, "weapon": {...}},
  // the weapon's keys as a pickup's in monsters.json.
  THeroLook = record
    SetName: string;
    // Where the arm turns: units from the corner of the frame that faces
    // right; facing left, it is mirrored with the frame
    ShoulderX: Integer;
    ShoulderY: Integer;
    // How far under the feet line the frame's bottom stands
    Sink: Integer;
    // From the hand along the shot to where a bullet is born
    MuzzleReach: Integer;
    Gun: THeroGun;
    function Custom: Boolean;
  end;

  TLevel = class
  private
    FId: string;
    FTitle: TLocalizedText;
    FAssetsDir: string;
    FSpriteSets: TArray<string>;
    FObjectSets: TArray<string>;
    FMusic: string;
    FHenshinPattern: string;
    FIntroText: TLocalizedText;
    FGridWidth: Integer;
    FGridHeight: Integer;
    FScreenCount: Integer;
    FTiles: TArray<TArray<TArray<Integer>>>; // [screen][row][col], 0-based
    FCollision: TArray<TArray<string>>;       // [screen][row], '1' = solid, '2' = deck
    // The rows erased, as the file has them, by screen and row
    FErasedRows: TDictionary<TPoint, string>;
    FTilePalette: TArray<string>;
    FBackgrounds: TArray<TBackgroundChange>;
    FObjects: TArray<TLevelObject>;
    FPads: TArray<TPadPlacement>;
    FPadGroups: TArray<TPadGroup>;
    FCarousels: TArray<TCarousel>;
    FRespawns: TArray<TRespawnPoint>;
    FShutDoors: TArray<Integer>; // 1-based screens
    FSealedDoors: TArray<Integer>; // 1-based screens
    FEntities: TArray<TEntityPlacement>;
    FScreenTriggers: TArray<TScreenTrigger>;
    FEvents: TArray<TLevelEvent>;
    FScenes: TArray<TLevelScene>;
    FDynamics: TDynamicObjects;
    FFarPlane: TFarPlaneDef;
    FTitles: TTitlesDef;
    FRoom: TLevelRoom;
    FHeroLook: THeroLook;
    procedure ParseRoot(const ARoot: TJSONObject; const ALevelDir: string);
    procedure ParseTiles(const ATiles: TJSONObject);
    procedure ParseEntities(const AArr: TJSONArray);
    procedure ParseScreenTriggers(const AArr: TJSONArray);
    procedure ParseBackgrounds(const AArr: TJSONArray);
    procedure CheckCollisionRow(AScreen, ARow: Integer);
    procedure AddCollisionDecks;
    procedure ParseObjects(const AArr: TJSONArray);
    procedure ParseRespawns(const AArr: TJSONArray);
    procedure CheckRespawns;
    procedure CheckRespawnCell(const APoint: TRespawnPoint);
    procedure CheckEventRespawns(const AEvent: TLevelEvent);
    procedure CheckEventSphere(const AEvent: TLevelEvent);
    procedure CheckShutDoors;
    procedure CheckFarPlane;
    function RespawnHasFloor(const APoint: TRespawnPoint): Boolean;
    procedure CheckPads;
    procedure CheckPadGroups;
    procedure CheckPadGroup(const AGroup: TPadGroup);
    procedure CheckPadGroupZone(const AGroup: TPadGroup);
    function StandsGrounded(const APad: TPadPlacement): Boolean;
    procedure CheckPadGroupLinks;
    function TryFindWall(AScreen: Integer; const AZone: TPadZone;
      out ACol, ARow: Integer): Boolean;
    procedure CheckPadPlunge(const APad: TPadPlacement);
    procedure CheckPadShelf(const APad: TPadPlacement);
    procedure CheckPadStray(const APad: TPadPlacement);
    procedure CheckPadDrift(const APad: TPadPlacement);
    procedure PlaceCarouselPads;
    procedure CheckCarousels;
    procedure CheckCarouselPad(AIndex: Integer);
    procedure CheckCarouselRoom(const ACarousel: TCarousel);
    procedure CheckCarouselPair(const ACarousel: TCarousel; AFirst,
      ASecond: Integer);
    function RoomClear(AScreen: Integer; ALeft, ATop, ARight,
      ABottom: Double): Boolean;
    procedure SeatEntities;
    procedure SeatEntity(var AEntity: TEntityPlacement);
    procedure CheckEvents;
    procedure CheckScenes;
    procedure CheckSceneCue(const AScene: TLevelScene; const ACue: TSceneCue);
    procedure CheckDormantPads;
    procedure CheckEventTargets(const AEvent: TLevelEvent);
    procedure CheckEventTarget(const AEventId: string;
      const AAction: TEventAction);
    procedure CheckFlyIn(const AEventId, ATarget: string);
    procedure CheckDynamics;
    procedure CheckDynamicScreens(const APlacement: TDynamicPlacement);
    procedure CheckDynamicParent(const ATag: string);
    procedure CheckCraftAhead(AIndex: Integer);
    procedure CheckMonsterParent(const ATag: string);
  public
    destructor Destroy; override;
    procedure LoadFromFile(const AFileName: string);

    // Tile palette index at a cell; EmptyTile when nothing is there.
    // AScreen is 1-based, AX/AY are 0-based within the screen.
    function TileAt(AScreen, AX, AY: Integer): Integer;
    // Collision layer: True = solid wall (the .msv first byte of a pair).
    function SolidAt(AScreen, AX, AY: Integer): Boolean;
    // The same for a point of the screen, in screen units
    function SolidAtPoint(AScreen: Integer; AX, AY: Single): Boolean;
    // The row ARow (0-based) of AScreen is air from now on, until the
    // rows are restored; nothing for a row erased already
    procedure EraseRow(AScreen, ARow: Integer);
    // Every erased row is back as the file has it
    procedure RestoreRows;
    // Backdrop active on a given screen (last change wins); Image = ''
    // when the level defines none.
    function BackgroundFor(AScreen: Integer): TBackgroundChange;
    // False - the level names no backdrop at all: it stands on black and
    // ships no set of them
    function HasBackdrops: Boolean;
    // The respawn point of a screen; False when the level names none
    function TryFindRespawn(AScreen: Integer;
      out APoint: TRespawnPoint): Boolean;
    // The way on out of the screen is shut until an event of the screen
    // opens it (the openDoor action); the door is not seen, the hero stops
    // at the threshold. JSON: "shutDoors": [10, 11]. A sealed door is shut
    // for good and no event may open it: the level ends on that screen by
    // its own events. JSON: "sealedDoors": [13].
    function DoorShutOn(AScreen: Integer): Boolean;

    property Id: string read FId;
    property Title: TLocalizedText read FTitle;
    property AssetsDir: string read FAssetsDir;
    // Environment sprite sets, in resolution order: the first declared
    // set containing a name wins. Tiles only - screen backdrops follow
    // the <assetsDir>-backdrops convention and never appear here.
    property SpriteSets: TArray<string> read FSpriteSets;
    // Shared object art the level uses besides its own
    // <assetsDir>-objects set, searched after it in declaration order:
    // the static objects and the dynamic objects' maps. JSON:
    // "objectSets": ["sky"].
    property ObjectSets: TArray<string> read FObjectSets;
    property Music: string read FMusic;
    // The word of the pattern the orbs of the henshin build on this
    // level; '' = the game's default one. JSON: "henshinPattern".
    property HenshinPattern: string read FHenshinPattern;
    // Story text shown before the level starts; '' = jump straight in.
    property IntroText: TLocalizedText read FIntroText;
    property GridWidth: Integer read FGridWidth;
    property GridHeight: Integer read FGridHeight;
    property ScreenCount: Integer read FScreenCount;
    property TilePalette: TArray<string> read FTilePalette;
    property Backgrounds: TArray<TBackgroundChange> read FBackgrounds;
    // Every screen's objects, in file order - later ones draw over
    // earlier ones
    property Objects: TArray<TLevelObject> read FObjects;
    // Platforms apart from the grid, in file order (Levels.Pads), then the
    // decks of the collision grid by screen and row
    property Pads: TArray<TPadPlacement> read FPads;
    // Pads rebuilt together, in file order (Levels.Pads)
    property PadGroups: TArray<TPadGroup> read FPadGroups;
    // Pads flying round a track, in file order (Levels.Carousels)
    property Carousels: TArray<TCarousel> read FCarousels;
    // Where a pit and death return the hero, a screen each at most
    property Respawns: TArray<TRespawnPoint> read FRespawns;
    property Entities: TArray<TEntityPlacement> read FEntities;
    // The triggers that belong to a screen itself, in file order
    property ScreenTriggers: TArray<TScreenTrigger> read FScreenTriggers;
    // The level's events, in file order (Levels.Events); the game runs
    // them through Events.Director
    property Events: TArray<TLevelEvent> read FEvents;
    // The level's scenes, in file order (Levels.Scenes); its events start
    // them, the game plays them through Scenes.Director
    property Scenes: TArray<TLevelScene> read FScenes;
    // Owned by the level and kept through a restart: a lamp keeps its
    // rhythm; only what a re-armed event changed goes back
    property Dynamics: TDynamicObjects read FDynamics;
    // The far plane of a chase (Levels.FarPlane); Screen 0 - none
    property FarPlane: TFarPlaneDef read FFarPlane;
    // The titles that close the level (Levels.Titles); not Present - none
    property Titles: TTitlesDef read FTitles;
    property Room: TLevelRoom read FRoom;
    property HeroLook: THeroLook read FHeroLook;
  end;

implementation

uses
  System.Math, Render.Sprites, Game.Space, Levels.Rigs;

resourcestring
  SLevelFileNotFound = 'Level file not found: %s';
  SLevelParseFailed = 'Level "%s": invalid JSON';
  SLevelBadRowWidth = 'Level "%s": screen %d row %d has %d cells, '
    + 'expected %d';
  SLevelBadRowCount = 'Level "%s": screen %d has %d %s rows, expected %d';
  SLevelBadCollision = 'Level "%s": screen %d collision row %d is '
    + '%d chars, expected %d';
  SLevelBadCollisionChar = 'Level "%s": screen %d collision row %d column '
    + '%d is "%s", expected 0, 1 or 2';
  SLevelBadScreen = 'TileAt: screen %d out of 1..%d';
  SLevelBadGrade = 'Level entity "%s": unknown difficulty id "%s"';
  SLevelEventBadScreen = 'Level "%s": event "%s" sits on screen %d of %d';
  SLevelEventTagUnknown = 'Level "%s": event "%s" waits for tag "%s", '
    + 'which no entity carries';
  SLevelObjectBadScreen = 'Level "%s": object "%s" sits on screen %d of %d';
  SLevelObjectBadWidth = 'Level "%s": object "%s" is %d units wide';
  SLevelBadRoom = 'Level "%s": the room spans cells %d..%d of %d';
  SLevelBadShoulder = 'Level "%s": the hero''s shoulder takes two numbers, '
    + 'not %d';
  SLevelDynamicBadScreen = 'Level "%s": a dynamic object stands on screens '
    + '%d..%d of %d';
  SLevelEventTargetUnknown = 'Level "%s": event "%s" turns "%s", '
    + 'which no dynamic object carries';
  SLevelEventSceneUnknown = 'Level "%s": event "%s" begins the scene "%s", '
    + 'which the level does not have';
  SLevelSceneBadScreen = 'Level "%s": scene "%s" plays on screen %d of %d';
  SLevelSceneCraftUnknown = 'Level "%s": scene "%s" moves "%s", which no '
    + 'craft carries';
  SLevelScenePartUnknown = 'Level "%s": scene "%s" tracks the part "%s" of '
    + '"%s", but no craft of that tag has one that turns or slides';
  SLevelSceneBeamUnknown = 'Level "%s": scene "%s" aims "%s", which no beam '
    + 'and no lightning carries';
  SLevelSceneLightUnknown = 'Level "%s": scene "%s" fades "%s", which no '
    + 'dynamic object carries';
  SLevelSceneMonsterUnknown = 'Level "%s": scene "%s" names the monster '
    + '"%s", which no entity carries and the scene does not bring';
  SLevelScenePadUnknown = 'Level "%s": scene "%s" names the pad "%s", which '
    + 'no pad of its screen carries';
  SLevelPadNeverWakes = 'Level "%s": pad "%s" is dormant, and no scene wakes '
    + 'it';
  SLevelEventSunUnknown = 'Level "%s": event "%s" turns the sun of "%s", '
    + 'which no globe carries';
  SLevelEventTacticsUnknown = 'Level "%s": event "%s" sets the tactics of '
    + '"%s", which no entity carries';
  SLevelEventRebuildUnknown = 'Level "%s": event "%s" rebuilds "%s", which '
    + 'no pad group carries';
  SLevelEventRestoreUnknown = 'Level "%s": event "%s" restores "%s", which '
    + 'no pad group carries';
  SLevelEventFlyInUnknown = 'Level "%s": event "%s" flies in "%s", which '
    + 'no parked pad group and no parked carousel carries';
  SLevelEventFlyInTwoKinds = 'Level "%s": event "%s" flies in "%s", which '
    + 'both a pad group and a carousel carry - it cannot tell which';
  SLevelEventBankUnknown = 'Level "%s": event "%s" tells the bank "%s", '
    + 'which no shelf carries';
  SLevelEventBreakUnknown = 'Level "%s": event "%s" breaks "%s", which no '
    + 'carousel that may break carries';
  SLevelPadGroupNoConductor = 'Level "%s": pad group "%s" follows "%s", '
    + 'which no entity on its screen carries';
  SLevelPadGroupNoAlarm = 'Level "%s": pad group "%s" lights "%s", which no '
    + 'dynamic object carries';
  SLevelDynamicNoParent = 'Level "%s": a dynamic object hangs on "%s", '
    + 'a tag no object, no pad, no entity, no spawned body and no craft '
    + 'carries';
  SLevelDynamicTwoKinds = 'Level "%s": tag "%s" is carried by more than '
    + 'one of an object, a pad, an entity, a spawned body and a craft - a '
    + 'dynamic object hung on it cannot tell which';
  SLevelDynamicCraftBehind = 'Level "%s": dynamic object #%d hangs on the '
    + 'craft "%s", which comes after it - a craft goes first, or what hangs '
    + 'on it lags a tick behind';
  SLevelDynamicTwoMonsters = 'Level "%s": two monsters tagged "%s" live '
    + 'on one difficulty - a dynamic object hung on it cannot tell which';
  SLevelDynamicTwoParents = 'Level "%s": two objects tagged "%s" stand '
    + 'on screen %d - a dynamic object hung on it cannot tell which';
  SLevelPadBadScreen = 'Level "%s": pad "%s" sits on screen %d of %d';
  SLevelPadTwoTags = 'Level "%s": two pads are tagged "%s"';
  SLevelPadStopOff = 'Level "%s": pad "%s" travels off its screen, to '
    + '(%g, %g)';
  SLevelPadPlungeMoves = 'Level "%s": pad "%s" plunges and travels a path '
    + 'or joins a group - a pad that plunges stands on its place';
  SLevelPadPlungeWall = 'Level "%s": pad "%s" plunges into a wall, cell '
    + '(%d, %d) - a pad that plunges falls out of its screen';
  SLevelPadShelfBusy = 'Level "%s": pad "%s" is a shelf that plunges or '
    + 'joins a group - a shelf leaves the front by its program alone';
  SLevelPadStrayBusy = 'Level "%s": pad "%s" strays and travels a path, '
    + 'plunges, is a shelf, joins a group or rides a carousel - its cycle '
    + 'alone moves it';
  SLevelPadDriftBusy = 'Level "%s": pad "%s" drifts and travels a path, '
    + 'plunges, is a shelf, joins a group, rides a carousel, strays or '
    + 'sleeps for a scene - the game alone sends it';
  SLevelPadStrayOutOfRoom = 'Level "%s": pad "%s" strays in a zone outside '
    + 'its room - the screen less a cell at the left, the right and the top';
  SLevelPadStrayRowShut = 'Level "%s": pad "%s" strays along row %d, which '
    + 'a wall crosses between the walls of the room';
  SLevelPadStrayColumnShut = 'Level "%s": pad "%s" strays down column %d, '
    + 'which a wall crosses between the top of the room and the bottom';
  SLevelEventStraysUnknown = 'Level "%s": event "%s" tells the flock "%s", '
    + 'which no pad strays in';
  SLevelPadGroupBadScreen = 'Level "%s": pad group "%s" sits on screen %d '
    + 'of %d';
  SLevelPadGroupTwoTags = 'Level "%s": two pad groups are tagged "%s"';
  SLevelPadGroupBadZone = 'Level "%s": pad group "%s" has a zone off its '
    + 'screen or less than three cells either way';
  SLevelPadGroupWall = 'Level "%s": pad group "%s" has a wall in its zone, '
    + 'cell (%d, %d)';
  SLevelPadGroupFarFlight = 'Level "%s": pad group "%s" flies %d cells far, '
    + 'more than its zone holds';
  SLevelPadGroupUnknown = 'Level "%s": pad "%s" joins group "%s", which '
    + 'no pad group carries';
  SLevelPadGroupBadCell = 'Level "%s": pad "%s" of group "%s" does not fill '
    + 'one cell of its screen';
  SLevelPadGroupGrounded = 'Level "%s": pad "%s" of group "%s" stands '
    + 'outside the zone in a wall or flush on one - no flight takes it off';
  SLevelPadGroupPath = 'Level "%s": pad "%s" of group "%s" travels a path - '
    + 'a rebuild flies it';
  SLevelPadGroupStranger = 'Level "%s": pad "%s" stands in the zone of '
    + 'group "%s" and is not of it';
  SLevelPadGroupBadCount = 'Level "%s": pad group "%s" has %d pads, takes '
    + '%d to %d';
  SLevelCarouselBadScreen = 'Level "%s": carousel "%s" sits on screen %d '
    + 'of %d';
  SLevelCarouselTwoTags = 'Level "%s": two carousels are tagged "%s"';
  SLevelCarouselEmpty = 'Level "%s": carousel "%s" carries no pad';
  SLevelCarouselUnknown = 'Level "%s": %s rides carousel "%s", which no '
    + 'carousel carries';
  SLevelCarouselScreen = 'Level "%s": %s sits on screen %d and rides '
    + 'carousel "%s" of screen %d';
  SLevelCarouselBusy = 'Level "%s": %s rides a carousel and travels a '
    + 'path, plunges, is a shelf or joins a group - the carousel alone '
    + 'moves it';
  SLevelCarouselWall = 'Level "%s": carousel "%s" takes %s into a wall or '
    + 'off the screen, its deck at (%g, %g) - its body and the room of its '
    + 'riders, a cell each way, must stay clear';
  SLevelCarouselCrowded = 'Level "%s": carousel "%s" takes the bodies of '
    + 'two of its pads into one another, the decks at (%g, %g)';
  SLevelEntitySeatPlaced = 'Level "%s": entity "%s" on screen %d sits on '
    + '"%s" and is given an x, a y or a shiftX - the seat places it';
  SLevelEntitySeatUnknown = 'Level "%s": entity "%s" on screen %d sits on '
    + '"%s", which no pad carries';
  SLevelEntitySeatScreen = 'Level "%s": entity "%s" on screen %d sits on '
    + '"%s", a pad of screen %d';
  SLevelRespawnBadScreen = 'Level "%s": a respawn point sits on screen %d '
    + 'of %d';
  SLevelRespawnTwice = 'Level "%s": screen %d has two respawn points';
  SLevelRespawnOffGrid = 'Level "%s": the respawn point of screen %d names '
    + 'the cell (%d, %d), off the grid';
  SLevelRespawnInWall = 'Level "%s": the respawn point of screen %d stands '
    + 'in a wall';
  SLevelRespawnOverPit = 'Level "%s": the respawn point of screen %d has no '
    + 'floor under it - a wall, or the deck of a pad that stands still';
  SLevelEventCellOff = 'Level "%s": event "%s" waits for the hero in the '
    + 'cell (%d, %d), off the grid';
  SLevelEventSphereOff = 'Level "%s": event "%s" forms the sphere in the '
    + 'cell (%d, %d), off the grid';
  SLevelEventNoSphere = 'Level "%s": event "%s" waits for the sphere of '
    + 'screen %d, which no event of the screen forms';
  SLevelEventHintUnknown = 'Level "%s": event "%s" waits for the hint of '
    + '"%s", which no event of screen %d types';
  SLevelDoorBadScreen = 'Level "%s": "shutDoors" or "sealedDoors" names '
    + 'screen %d of %d';
  SLevelDoorTwice = 'Level "%s": "shutDoors" and "sealedDoors" name screen '
    + '%d twice';
  SLevelDoorSealedOpens = 'Level "%s": event "%s" opens the door of screen '
    + '%d, which the level seals for good';
  SLevelDoorNeverOpens = 'Level "%s": the door of screen %d is shut and no '
    + 'event of the screen opens it';
  SLevelDoorNotShut = 'Level "%s": event "%s" opens the door of screen %d, '
    + 'which the level does not shut';
  SLevelFarPlaneBadScreen = 'Level "%s": its far plane stands on screen %d '
    + 'of %d';
  SLevelFarPlaneNoSet = 'Level "%s": its far plane draws from set "%s", '
    + 'which "objectSets" does not list';
  SLevelFinaleNoTrial = 'Level "%s": %s names a finale but no gravelBoss';
  SLevelFinaleNoMonster = 'Level "%s": %s names a finale with no "monster"';
  SLevelFinaleBadCount = 'Level "%s": %s names a finale whose "count" is not '
    + 'a number above zero on every grade';
  SLevelFinaleBadAlive = 'Level "%s": %s names a finale with "alive" %d, '
    + 'not above zero';

class function TDifficultyValue.Uniform(AValue: Integer): TDifficultyValue;
begin
  for var Grade := Low(TDifficulty) to High(TDifficulty) do
    Result.Values[Grade] := AValue;
end;

function TDifficultyValue.ForGrade(AGrade: TDifficulty): Integer;
begin
  Result := Values[AGrade];
end;

destructor TLevel.Destroy;
begin
  FErasedRows.Free;
  FDynamics.Free;
  inherited;
end;

// The single reader for per-difficulty numbers - every future field
// that wants a difficulty split (override lives, trigger values, ...)
// plugs in here. False = key absent or of a shape we do not speak.
function TryReadDifficultyValue(const AObj: TJSONObject; const AKey: string;
  out AValue: TDifficultyValue): Boolean;
begin
  var Raw := AObj.GetValue(AKey);
  if Raw = nil then
    Exit(False);

  if Raw is TJSONNumber then
  begin
    AValue := TDifficultyValue.Uniform(TJSONNumber(Raw).AsInt);
    Exit(True);
  end;

  if Raw is TJSONObject then
  begin
    // Missing grades inherit "normal" - a level may split only where
    // it cares. The ids are the config protocol vocabulary.
    var Base := TJSONObject(Raw).GetValue<Integer>(DifficultyIds[dfNormal], 0);
    for var Grade := Low(TDifficulty) to High(TDifficulty) do
      AValue.Values[Grade] :=
        TJSONObject(Raw).GetValue<Integer>(DifficultyIds[Grade], Base);
    Exit(True);
  end;

  Result := False; // a string or an array here is a level-file typo
end;

// "difficulty": ["hard", "wild"] -> a grade set; nil array = all grades.
// A typo raises instead of silently thinning a grade: a monster
// mysteriously absent on 'wildd' is a debugging season, not a feature.
function ParseGrades(const AArr: TJSONArray;
  const AEntityId: string): TDifficultyGrades;

  function GradeOf(const AId: string): TDifficulty;
  begin
    for var Grade := Low(TDifficulty) to High(TDifficulty) do
      if SameText(AId, DifficultyIds[Grade]) then
        Exit(Grade);
    raise ELevelError.CreateFmt(SLevelBadGrade, [AEntityId, AId]);
  end;

begin
  if AArr = nil then
    Exit(AllDifficultyGrades);
  Result := [];
  for var Item in AArr do
    Include(Result, GradeOf(Item.Value));
end;

function TLevel.TileAt(AScreen, AX, AY: Integer): Integer;
begin
  if (AScreen < 1) or (AScreen > FScreenCount) then
    raise ELevelError.CreateFmt(SLevelBadScreen, [AScreen, FScreenCount]);
  if (AX < 0) or (AX >= FGridWidth) or (AY < 0) or (AY >= FGridHeight) then
    Exit(EmptyTile); // off-grid is empty, callers need not clamp

  Result := FTiles[AScreen - 1][AY][AX];
end;

function TLevel.BackgroundFor(AScreen: Integer): TBackgroundChange;
begin
  Result := Default(TBackgroundChange);
  for var Change in FBackgrounds do
    if Change.FromScreen <= AScreen then
      Result := Change;
end;

function THeroLook.Custom: Boolean;
begin
  Result := SetName <> '';
end;

function TLevel.HasBackdrops: Boolean;
begin
  Result := Length(FBackgrounds) > 0;
end;

procedure TLevel.LoadFromFile(const AFileName: string);
var
  Root: TJSONObject;
begin
  if not FileExists(AFileName) then
    raise ELevelError.CreateFmt(SLevelFileNotFound, [AFileName]);

  Root := TJSONObject.ParseJSONValue(
    TFile.ReadAllText(AFileName, TEncoding.UTF8)) as TJSONObject;
  if Root = nil then
    raise ELevelError.CreateFmt(SLevelParseFailed, [AFileName]);
  try
    ParseRoot(Root, ExtractFilePath(AFileName));
  finally
    Root.Free;
  end;
end;

// An absent list is an empty one
function ReadSetNames(const ARoot: TJSONObject;
  const AKey: string): TArray<string>;
var
  SetNames: TJSONArray;
begin
  Result := [];
  if ARoot.TryGetValue<TJSONArray>(AKey, SetNames) then
    for var Name in SetNames do
      Result := Result + [Name.Value];
end;

function PadWearer(const APad: TPadPlacement): TRigWearer;
begin
  Result.Tag := APad.Tag;
  Result.Name := PadRigName(APad);
  Result.Rigs := APad.Rigs;
end;

// A placement as the errors of its rigs call it: by the tag, without one
// by what stands where
function EntityRigName(const AEntity: TEntityPlacement): string;
begin
  if AEntity.Tag <> '' then
    Exit(Format('entity "%s"', [AEntity.Tag]));
  Result := Format('entity "%s" on screen %d, cell (%d, %d)',
    [AEntity.MonsterId, AEntity.Screen, AEntity.X, AEntity.Y]);
end;

function EntityWearer(const AEntity: TEntityPlacement): TRigWearer;
begin
  Result.Tag := AEntity.Tag;
  Result.Name := EntityRigName(AEntity);
  Result.Rigs := AEntity.Rigs;
end;

// A body an event spawns has no placement: its rigs hang on its tag at
// load and find it once it is let in
function SpawnWearer(const AEventId: string;
  const AOrders: TSpawnOrders): TRigWearer;
begin
  Result.Tag := AOrders.Tag;
  Result.Name := Format('spawn of event "%s"', [AEventId]);
  Result.Rigs := AOrders.Rigs;
end;

// The look a pad of a carousel that may break takes when it breaks: its
// rigs hang on a tag made from the pad's. A pad with no tag gives none, and
// the rigs refuse it.
function FailingWearer(const APad: TPadPlacement;
  const AFailing: TCarouselFailing): TRigWearer;
begin
  Result.Tag := '';
  if APad.Tag <> '' then
    Result.Tag := FailingRigTag(APad.Tag);
  Result.Name := PadRigName(APad) + ' broken';
  Result.Rigs := AFailing.Rigs;
end;

// The pads first, each with its failing look after it, then the
// placements, then the spawned bodies, each in file order. A haze paints
// over the ones hung before it: the order is the order they are drawn in.
function RigWearersOf(const APads: TArray<TPadPlacement>;
  const ACarousels: TArray<TCarousel>;
  const AEntities: TArray<TEntityPlacement>;
  const AEvents: TArray<TLevelEvent>): TArray<TRigWearer>;
var
  Carousel: TCarousel;
begin
  Result := [];
  for var Pad in APads do
  begin
    Result := Result + [PadWearer(Pad)];
    var Breaks := TryFindCarousel(ACarousels, Pad.Carousel, Carousel) and
      Carousel.Failing.Breaks;
    if Breaks then
      Result := Result + [FailingWearer(Pad, Carousel.Failing)];
  end;
  for var Entity in AEntities do
    Result := Result + [EntityWearer(Entity)];
  for var Event in AEvents do
    for var Action in Event.Actions do
      if Action.Kind = eaSpawn then
        Result := Result + [SpawnWearer(Event.Id, Action.Spawn)];
end;

function ReadRoom(const ARoot: TJSONObject; const ALevelId: string;
  AGridWidth: Integer): TLevelRoom;
begin
  Result.Left := 0;
  Result.Right := AGridWidth * TileSize;
  var RoomObj := ARoot.GetValue<TJSONObject>('room', nil);
  if RoomObj = nil then
    Exit;

  var LeftCell := RoomObj.GetValue<Integer>('left');
  var RightCell := RoomObj.GetValue<Integer>('right');
  if (LeftCell < 0) or (RightCell > AGridWidth) or (LeftCell >= RightCell) then
    raise ELevelError.CreateFmt(SLevelBadRoom,
      [ALevelId, LeftCell, RightCell, AGridWidth]);
  Result.Left := LeftCell * TileSize;
  Result.Right := RightCell * TileSize;
end;

function ReadHeroGun(const AHeroObj: TJSONObject): THeroGun;
begin
  Result := Default(THeroGun);
  var GunObj := AHeroObj.GetValue<TJSONObject>('weapon', nil);
  if GunObj = nil then
    Exit;
  Result.Given := True;
  Result.WeaponType := GunObj.GetValue<Integer>('weaponType');
  Result.FireCooldown := GunObj.GetValue<Integer>('fireCooldown');
  Result.BulletSpeed := GunObj.GetValue<Integer>('bulletSpeed');
  Result.BulletGravity := GunObj.GetValue<Integer>('bulletGravity');
end;

function ReadHeroLook(const ARoot: TJSONObject;
  const ALevelId: string): THeroLook;
begin
  Result := Default(THeroLook);
  var HeroObj := ARoot.GetValue<TJSONObject>('hero', nil);
  if HeroObj = nil then
    Exit;

  Result.SetName := HeroObj.GetValue<string>('set');
  var Shoulder := HeroObj.GetValue<TJSONArray>('shoulder');
  if Shoulder.Count <> 2 then
    raise ELevelError.CreateFmt(SLevelBadShoulder, [ALevelId, Shoulder.Count]);
  Result.ShoulderX := Shoulder.Items[0].GetValue<Integer>;
  Result.ShoulderY := Shoulder.Items[1].GetValue<Integer>;
  Result.Sink := HeroObj.GetValue<Integer>('sink', 0);
  Result.MuzzleReach := HeroObj.GetValue<Integer>('muzzleReach', 0);
  Result.Gun := ReadHeroGun(HeroObj);
end;

// A list of screens, 1-based; none for a list the level leaves out
function ReadScreens(const AArr: TJSONArray): TArray<Integer>;
begin
  Result := [];
  if AArr = nil then
    Exit;
  for var Item in AArr do
    Result := Result + [Item.GetValue<Integer>];
end;

procedure TLevel.ParseRoot(const ARoot: TJSONObject; const ALevelDir: string);
begin
  FId := ARoot.GetValue<string>('id');
  FTitle := ReadLocalizedText(ARoot, 'title', FId);
  FAssetsDir := ARoot.GetValue<string>('assetsDir', '');

  FSpriteSets := ReadSetNames(ARoot, 'spriteSets');
  FObjectSets := ReadSetNames(ARoot, 'objectSets');
  FMusic := ARoot.GetValue<string>('music', '');
  FHenshinPattern := ARoot.GetValue<string>('henshinPattern', '');
  FIntroText := ReadLocalizedText(ARoot, 'introText');

  var Grid := ARoot.GetValue<TJSONObject>('grid');
  FGridWidth := Grid.GetValue<Integer>('width');
  FGridHeight := Grid.GetValue<Integer>('height');
  FRoom := ReadRoom(ARoot, FId, FGridWidth);
  FHeroLook := ReadHeroLook(ARoot, FId);

  var PaletteArr := ARoot.GetValue<TJSONArray>('tilePalette');
  SetLength(FTilePalette, PaletteArr.Count);
  for var i := 0 to PaletteArr.Count - 1 do
    FTilePalette[i] := PaletteArr.Items[i].Value;

  ParseTiles(ARoot.GetValue<TJSONObject>('tiles'));
  ParseBackgrounds(ARoot.GetValue<TJSONArray>('backgrounds'));
  ParseObjects(ARoot.GetValue<TJSONArray>('objects', nil));
  ParseEntities(ARoot.GetValue<TJSONArray>('entities'));
  ParseScreenTriggers(ARoot.GetValue<TJSONArray>('screenTriggers', nil));
  // Pads before the dynamics: a dynamic object may hang on one
  FPads := ParsePads(ARoot, FId);
  // Before the checks: a deck is a pad as they see it
  AddCollisionDecks;
  // Before the checks of the pads: a carousel puts its pads' places
  FCarousels := ParseCarousels(ARoot, FId);
  PlaceCarouselPads;
  CheckPads;
  CheckCarousels;
  FPadGroups := ParsePadGroups(ARoot, FId);
  CheckPadGroups;
  // After the pads: an entity may sit on one
  SeatEntities;
  // After the pads: a point may stand over the deck of one
  ParseRespawns(ARoot.GetValue<TJSONArray>('respawns', nil));
  CheckRespawns;
  FDynamics := ParseDynamics(ARoot, FId);
  // Before the rigs: a body an event spawns may wear them
  FEvents := ParseLevelEvents(ARoot, FId);
  // Before the checks: the parts of a rig are dynamic objects as the
  // rest, and a group's alarm lamps may be among them
  WearRigs(ARoot, FId, RigWearersOf(FPads, FCarousels, FEntities, FEvents),
    FDynamics);
  CheckDynamics;
  CheckPadGroupLinks;
  // After the dynamics: a scene moves a craft by its tag
  FScenes := ParseLevelScenes(ARoot, FId);
  CheckScenes;
  // After the dynamics: an event may name a dynamic object's tag; after
  // the scenes: it may begin one
  CheckEvents;
  // After the events: a shut door needs one to open it
  FShutDoors := ReadScreens(ARoot.GetValue<TJSONArray>('shutDoors', nil));
  FSealedDoors := ReadScreens(ARoot.GetValue<TJSONArray>('sealedDoors', nil));
  CheckShutDoors;
  FFarPlane := ReadFarPlane(ARoot, FId, ALevelDir);
  CheckFarPlane;
  FTitles := ReadTitles(ARoot, FId, ALevelDir);
end;

function AnyPlacementTagged(const AEntities: TArray<TEntityPlacement>;
  const ATag: string): Boolean;
begin
  for var Entity in AEntities do
    if Entity.Tag = ATag then
      Exit(True);
  Result := False;
end;

function PadGroupsTagged(const AGroups: TArray<TPadGroup>;
  const ATag: string): Integer;
begin
  Result := 0;
  for var Group in AGroups do
    if Group.Tag = ATag then
      Inc(Result);
end;

function AnyParkedGroupTagged(const AGroups: TArray<TPadGroup>;
  const ATag: string): Boolean;
begin
  for var Group in AGroups do
    if Group.Parked and (Group.Tag = ATag) then
      Exit(True);
  Result := False;
end;

function AnyParkedCarouselTagged(const ACarousels: TArray<TCarousel>;
  const ATag: string): Boolean;
var
  Carousel: TCarousel;
begin
  Result := TryFindCarousel(ACarousels, ATag, Carousel) and Carousel.Parked;
end;

function AnyBreakingCarouselTagged(const ACarousels: TArray<TCarousel>;
  const ATag: string): Boolean;
var
  Carousel: TCarousel;
begin
  Result := TryFindCarousel(ACarousels, ATag, Carousel) and
    Carousel.Failing.Breaks;
end;

function AnyPadOfFlock(const APads: TArray<TPadPlacement>;
  const AFlock: string): Boolean;
begin
  for var Pad in APads do
    if Pad.Stray.Strays and (Pad.Stray.Flock = AFlock) then
      Exit(True);
  Result := False;
end;

function AnyShelfOfBank(const APads: TArray<TPadPlacement>;
  const ABank: string): Boolean;
begin
  for var Pad in APads do
    if Pad.Shelf.Slides and Pad.Shelf.InBank(ABank) then
      Exit(True);
  Result := False;
end;

// An event off the screen list never fires; one watching a tag no
// entity carries fires at once or never; one turning a tag no dynamic
// object carries turns nothing. Typos all - they die at load, not
// mid-level.
procedure TLevel.CheckEvents;
begin
  for var Event in FEvents do
  begin
    if (Event.Screen < 1) or (Event.Screen > FScreenCount) then
      raise ELevelError.CreateFmt(SLevelEventBadScreen,
        [FId, Event.Id, Event.Screen, FScreenCount]);
    if (Event.Condition in TaggedConditions) and
      not AnyPlacementTagged(FEntities, Event.Tag) then
      raise ELevelError.CreateFmt(SLevelEventTagUnknown,
        [FId, Event.Id, Event.Tag]);
    var CellOff := (Event.CellX > FGridWidth) or (Event.CellY > FGridHeight);
    if (Event.Condition = ecHeroStands) and CellOff then
      raise ELevelError.CreateFmt(SLevelEventCellOff,
        [FId, Event.Id, Event.CellX, Event.CellY]);
    CheckEventTargets(Event);
    CheckEventRespawns(Event);
    CheckEventSphere(Event);
  end;
end;

function FormsSphere(const AEvent: TLevelEvent): Boolean;
begin
  for var Action in AEvent.Actions do
    if Action.Kind = eaSphere then
      Exit(True);
  Result := False;
end;

function AnyEventFormsSphereOn(const AEvents: TArray<TLevelEvent>;
  AScreen: Integer): Boolean;
begin
  for var Event in AEvents do
    if (Event.Screen = AScreen) and FormsSphere(Event) then
      Exit(True);
  Result := False;
end;

function TypesHint(const AEvent: TLevelEvent): Boolean;
begin
  for var Action in AEvent.Actions do
    if Action.Kind = eaHint then
      Exit(True);
  Result := False;
end;

// The event AId of the screen puts a hint in the terminal
function AnyEventTypesHint(const AEvents: TArray<TLevelEvent>;
  const AId: string; AScreen: Integer): Boolean;
begin
  for var Event in AEvents do
    if (Event.Screen = AScreen) and SameText(Event.Id, AId) and TypesHint(Event) then
      Exit(True);
  Result := False;
end;

// A sphere off the grid is never reached, a sphere waited for that no
// event forms keeps its door shut for good, and a hint waited for that no
// event of the screen types is a typo: all die at load
procedure TLevel.CheckEventSphere(const AEvent: TLevelEvent);
begin
  for var Action in AEvent.Actions do
  begin
    if Action.Kind <> eaSphere then
      Continue;
    if (Action.CellX > FGridWidth) or (Action.CellY > FGridHeight) then
      raise ELevelError.CreateFmt(SLevelEventSphereOff,
        [FId, AEvent.Id, Action.CellX, Action.CellY]);
  end;
  var SphereMissing := not AnyEventFormsSphereOn(FEvents, AEvent.Screen);
  if (AEvent.Condition = ecSphereTaken) and SphereMissing then
    raise ELevelError.CreateFmt(SLevelEventNoSphere,
      [FId, AEvent.Id, AEvent.Screen]);
  var HintMissing := not AnyEventTypesHint(FEvents, AEvent.HintEvent,
    AEvent.Screen);
  if (AEvent.Condition = ecHintTyped) and HintMissing then
    raise ELevelError.CreateFmt(SLevelEventHintUnknown,
      [FId, AEvent.Id, AEvent.HintEvent, AEvent.Screen]);
end;

function AnySceneCalled(const AScenes: TArray<TLevelScene>;
  const AId: string): Boolean;
begin
  for var Scene in AScenes do
    if SameText(Scene.Id, AId) then
      Exit(True);
  Result := False;
end;

// Some craft tagged ACraftTag has a part tagged APartTag that turns or
// slides
function AnyFollowerOf(ADynamics: TDynamicObjects;
  const ACraftTag, APartTag: string): Boolean;
begin
  for var DynamicObject in ADynamics do
  begin
    if not (DynamicObject is TCraft) or
      (DynamicObject.Placement.Tag <> ACraftTag) then
      Continue;
    if TCraft(DynamicObject).HasFollower(APartTag) then
      Exit(True);
  end;
  Result := False;
end;

// A scene off the screen list never plays; a cue naming what the level
// does not have does nothing
// The scene brings a body tagged ATag: on its timeline or in its
// aftermath
function SceneSpawns(const AScene: TLevelScene; const ATag: string): Boolean;
begin
  for var Cue in AScene.Cues + AScene.Aftermath do
    if (Cue.Kind = ckSpawn) and (Cue.Target = ATag) then
      Exit(True);
  Result := False;
end;

function AnyPadTaggedOn(const APads: TArray<TPadPlacement>;
  const ATag: string; AScreen: Integer): Boolean;
begin
  for var Pad in APads do
    if (Pad.Tag = ATag) and (Pad.Screen = AScreen) then
      Exit(True);
  Result := False;
end;

procedure TLevel.CheckScenes;
begin
  for var Scene in FScenes do
  begin
    if (Scene.Screen < 1) or (Scene.Screen > FScreenCount) then
      raise ELevelError.CreateFmt(SLevelSceneBadScreen,
        [FId, Scene.Id, Scene.Screen, FScreenCount]);
    for var Cue in Scene.Cues + Scene.Aftermath do
      CheckSceneCue(Scene, Cue);
  end;
  CheckDormantPads;
end;

// A pad asleep that no scene wakes would never be there at all
procedure TLevel.CheckDormantPads;
begin
  for var Pad in FPads do
  begin
    if not Pad.Dormant then
      Continue;
    var Woken := False;
    for var Scene in FScenes do
      for var Cue in Scene.Cues do
        if (Cue.Kind = ckWake) and (Cue.Target = Pad.Tag) then
          Woken := True;
    if not Woken then
      raise ELevelError.CreateFmt(SLevelPadNeverWakes, [FId, PadRigName(Pad)]);
  end;
end;

procedure TLevel.CheckSceneCue(const AScene: TLevelScene; const ACue: TSceneCue);
begin
  var SeatsOnPad := (ACue.Kind = ckSpawn) and (ACue.Seat <> '');
  var NamesPad := (ACue.Kind in ScenePadCues) or SeatsOnPad;
  if NamesPad then
  begin
    var PadTag := ACue.Target;
    if ACue.Kind = ckSpawn then
      PadTag := ACue.Seat;
    if not AnyPadTaggedOn(FPads, PadTag, AScene.Screen) then
      raise ELevelError.CreateFmt(SLevelScenePadUnknown,
        [FId, AScene.Id, PadTag]);
  end;
  case ACue.Kind of
    ckMove:
      if not FDynamics.AnyTagged(ACue.Target, TCraft) then
        raise ELevelError.CreateFmt(SLevelSceneCraftUnknown,
          [FId, AScene.Id, ACue.Target]);
    ckTrack:
      if not AnyFollowerOf(FDynamics, ACue.Target, ACue.Part) then
        raise ELevelError.CreateFmt(SLevelScenePartUnknown,
          [FId, AScene.Id, ACue.Part, ACue.Target]);
    ckAim:
      if not FDynamics.AnyTagged(ACue.Target, TBeam) and
        not FDynamics.AnyTagged(ACue.Target, TLightning) then
        raise ELevelError.CreateFmt(SLevelSceneBeamUnknown,
          [FId, AScene.Id, ACue.Target]);
    ckIntensity, ckPace:
      if not FDynamics.AnyTagged(ACue.Target) then
        raise ELevelError.CreateFmt(SLevelSceneLightUnknown,
          [FId, AScene.Id, ACue.Target]);
    ckHold, ckKill, ckRelease, ckRemove:
      if not AnyPlacementTagged(FEntities, ACue.Target) and
        not SceneSpawns(AScene, ACue.Target) then
        raise ELevelError.CreateFmt(SLevelSceneMonsterUnknown,
          [FId, AScene.Id, ACue.Target]);
  end;
  var MarksMonster := (ACue.Kind in [ckTrack, ckAim]) and
    (ACue.Mark = smMonster);
  var MarkKnown := AnyPlacementTagged(FEntities, ACue.MarkTag) or
    SceneSpawns(AScene, ACue.MarkTag);
  if MarksMonster and not MarkKnown then
    raise ELevelError.CreateFmt(SLevelSceneMonsterUnknown,
      [FId, AScene.Id, ACue.MarkTag]);
end;

procedure TLevel.CheckEventTargets(const AEvent: TLevelEvent);
begin
  for var Action in AEvent.Actions do
    CheckEventTarget(AEvent.Id, Action);
end;

procedure TLevel.CheckEventTarget(const AEventId: string;
  const AAction: TEventAction);
begin
  case AAction.Kind of
    eaIntensity:
      if not FDynamics.AnyTagged(AAction.Target) then
        raise ELevelError.CreateFmt(SLevelEventTargetUnknown,
          [FId, AEventId, AAction.Target]);
    eaSun:
      if not FDynamics.AnyTagged(AAction.Target, TSkyGlobe) then
        raise ELevelError.CreateFmt(SLevelEventSunUnknown,
          [FId, AEventId, AAction.Target]);
    eaTactics:
      if not AnyPlacementTagged(FEntities, AAction.Target) then
        raise ELevelError.CreateFmt(SLevelEventTacticsUnknown,
          [FId, AEventId, AAction.Target]);
    eaRebuild:
      if PadGroupsTagged(FPadGroups, AAction.Target) = 0 then
        raise ELevelError.CreateFmt(SLevelEventRebuildUnknown,
          [FId, AEventId, AAction.Target]);
    eaRestore:
      if PadGroupsTagged(FPadGroups, AAction.Target) = 0 then
        raise ELevelError.CreateFmt(SLevelEventRestoreUnknown,
          [FId, AEventId, AAction.Target]);
    eaFlyIn:
      CheckFlyIn(AEventId, AAction.Target);
    eaShelvesWake, eaShelvesSleep, eaShelvesProgram, eaMedkitsOnto,
    eaWaveOnto:
      if not AnyShelfOfBank(FPads, AAction.Target) then
        raise ELevelError.CreateFmt(SLevelEventBankUnknown,
          [FId, AEventId, AAction.Target]);
    eaCannons:
      if (AAction.Cannons.YieldBank <> '') and
        not AnyShelfOfBank(FPads, AAction.Cannons.YieldBank) then
        raise ELevelError.CreateFmt(SLevelEventBankUnknown,
          [FId, AEventId, AAction.Cannons.YieldBank]);
    eaBreakCarousel:
      if not AnyBreakingCarouselTagged(FCarousels, AAction.Target) then
        raise ELevelError.CreateFmt(SLevelEventBreakUnknown,
          [FId, AEventId, AAction.Target]);
    eaStrays, eaStraysLeave:
      if not AnyPadOfFlock(FPads, AAction.Target) then
        raise ELevelError.CreateFmt(SLevelEventStraysUnknown,
          [FId, AEventId, AAction.Target]);
    eaPress:
      for var Row in AAction.Press.Rows do
        if not AnyShelfOfBank(FPads, Row) then
          raise ELevelError.CreateFmt(SLevelEventBankUnknown,
            [FId, AEventId, Row]);
    eaScene:
      if not AnySceneCalled(FScenes, AAction.Target) then
        raise ELevelError.CreateFmt(SLevelEventSceneUnknown,
          [FId, AEventId, AAction.Target]);
  end;
end;

// The game asks the carousels first: a tag of both would never reach the
// group
procedure TLevel.CheckFlyIn(const AEventId, ATarget: string);
var
  Tagged: TCarousel;
begin
  var GroupParked := AnyParkedGroupTagged(FPadGroups, ATarget);
  var CarouselParked := AnyParkedCarouselTagged(FCarousels, ATarget);
  if not GroupParked and not CarouselParked then
    raise ELevelError.CreateFmt(SLevelEventFlyInUnknown,
      [FId, AEventId, ATarget]);
  var BothTagged := (PadGroupsTagged(FPadGroups, ATarget) > 0) and
    TryFindCarousel(FCarousels, ATarget, Tagged);
  if BothTagged then
    raise ELevelError.CreateFmt(SLevelEventFlyInTwoKinds,
      [FId, AEventId, ATarget]);
end;

function TLevel.TryFindRespawn(AScreen: Integer;
  out APoint: TRespawnPoint): Boolean;
begin
  APoint := Default(TRespawnPoint);
  for var Point in FRespawns do
    if Point.Screen = AScreen then
    begin
      APoint := Point;
      Exit(True);
    end;
  Result := False;
end;

procedure TLevel.ParseRespawns(const AArr: TJSONArray);
begin
  FRespawns := [];
  if AArr = nil then
    Exit;
  for var Item in AArr do
  begin
    var Obj := Item as TJSONObject;
    var Point: TRespawnPoint;
    Point.Screen := Obj.GetValue<Integer>('screen');
    Point.X := Obj.GetValue<Integer>('x');
    Point.Y := Obj.GetValue<Integer>('y');
    FRespawns := FRespawns + [Point];
  end;
end;

function TimesNamed(const AScreens: TArray<Integer>; AScreen: Integer): Integer;
begin
  Result := 0;
  for var Screen in AScreens do
    if Screen = AScreen then
      Inc(Result);
end;

function TLevel.DoorShutOn(AScreen: Integer): Boolean;
begin
  Result := TimesNamed(FShutDoors + FSealedDoors, AScreen) > 0;
end;

function OpensDoor(const AEvent: TLevelEvent): Boolean;
begin
  for var Action in AEvent.Actions do
    if Action.Kind = eaOpenDoor then
      Exit(True);
  Result := False;
end;

function AnyEventOpensDoorOn(const AEvents: TArray<TLevelEvent>;
  AScreen: Integer): Boolean;
begin
  for var Event in AEvents do
    if (Event.Screen = AScreen) and OpensDoor(Event) then
      Exit(True);
  Result := False;
end;

// A door that nothing opens shuts the level for good, and an opening on a
// screen with no shut door is a screen number gone astray: both die at
// load, as a respawn point over a pit does. A sealed door is shut for
// good on purpose, so an opening of it is the number gone astray.
procedure TLevel.CheckShutDoors;
begin
  var AllDoors := FShutDoors + FSealedDoors;
  for var Screen in AllDoors do
  begin
    if (Screen < 1) or (Screen > FScreenCount) then
      raise ELevelError.CreateFmt(SLevelDoorBadScreen,
        [FId, Screen, FScreenCount]);
    if TimesNamed(AllDoors, Screen) > 1 then
      raise ELevelError.CreateFmt(SLevelDoorTwice, [FId, Screen]);
  end;
  for var Screen in FShutDoors do
    if not AnyEventOpensDoorOn(FEvents, Screen) then
      raise ELevelError.CreateFmt(SLevelDoorNeverOpens, [FId, Screen]);
  for var Event in FEvents do
  begin
    if not OpensDoor(Event) then
      Continue;
    if TimesNamed(FSealedDoors, Event.Screen) > 0 then
      raise ELevelError.CreateFmt(SLevelDoorSealedOpens,
        [FId, Event.Id, Event.Screen]);
    if not DoorShutOn(Event.Screen) then
      raise ELevelError.CreateFmt(SLevelDoorNotShut,
        [FId, Event.Id, Event.Screen]);
  end;
end;

procedure TLevel.CheckFarPlane;
begin
  if not FFarPlane.Present then
    Exit;
  if FFarPlane.Screen > FScreenCount then
    raise ELevelError.CreateFmt(SLevelFarPlaneBadScreen,
      [FId, FFarPlane.Screen, FScreenCount]);
  for var SetName in FObjectSets do
    if SetName = FFarPlane.SetName then
      Exit;
  raise ELevelError.CreateFmt(SLevelFarPlaneNoSet, [FId, FFarPlane.SetName]);
end;

function RespawnsOn(const APoints: TArray<TRespawnPoint>;
  AScreen: Integer): Integer;
begin
  Result := 0;
  for var Point in APoints do
    if Point.Screen = AScreen then
      Inc(Result);
end;

// A wall below the cell, or under its middle the deck of a pad that
// stands still - one with no path, no group and no plunge, and no
// shelf: the hero put on the cell comes to rest. A pad that travels, is
// rebuilt, plunges or slides in may not be there when he arrives. A wall
// is the surer floor of the two: the boss's ram knocks even a still pad
// aside for a moment.
function TLevel.RespawnHasFloor(const APoint: TRespawnPoint): Boolean;
begin
  var Col := APoint.X - 1;
  for var Row := APoint.Y to FGridHeight - 1 do
    if SolidAt(APoint.Screen, Col, Row) then
      Exit(True);

  var Middle := Col * TileSize + TileSize div 2;
  var FeetY := APoint.Y * TileSize;
  for var Pad in FPads do
  begin
    var StandsStill := (Pad.Path.Route = prNone) and (Pad.Group = '') and
      (Pad.Carousel = '') and not Pad.Plunge.Plunges and not Pad.Shelf.Slides;
    var Under := (Pad.Screen = APoint.Screen) and (Pad.Y >= FeetY) and
      InRange(Middle, Pad.X, Pad.X + Pad.Width);
    if StandsStill and Under then
      Exit(True);
  end;
  Result := False;
end;

// A cell off the grid, in a wall or over a pit
procedure TLevel.CheckRespawnCell(const APoint: TRespawnPoint);
begin
  var OnGrid := InRange(APoint.X, 1, FGridWidth) and
    InRange(APoint.Y, 1, FGridHeight);
  if not OnGrid then
    raise ELevelError.CreateFmt(SLevelRespawnOffGrid,
      [FId, APoint.Screen, APoint.X, APoint.Y]);
  if SolidAt(APoint.Screen, APoint.X - 1, APoint.Y - 1) then
    raise ELevelError.CreateFmt(SLevelRespawnInWall, [FId, APoint.Screen]);
  if not RespawnHasFloor(APoint) then
    raise ELevelError.CreateFmt(SLevelRespawnOverPit, [FId, APoint.Screen]);
end;

// A point off the screen list or off the grid, two on one screen, one
// in a wall, one over a pit - the very loop a respawn point is there to
// break: typos all, they die at load
procedure TLevel.CheckRespawns;
begin
  for var Point in FRespawns do
  begin
    if (Point.Screen < 1) or (Point.Screen > FScreenCount) then
      raise ELevelError.CreateFmt(SLevelRespawnBadScreen,
        [FId, Point.Screen, FScreenCount]);
    if RespawnsOn(FRespawns, Point.Screen) > 1 then
      raise ELevelError.CreateFmt(SLevelRespawnTwice, [FId, Point.Screen]);
    CheckRespawnCell(Point);
  end;
end;

// A respawn action puts the checkpoint where a respawn point would stand:
// the cell it names is held to the same rules
procedure TLevel.CheckEventRespawns(const AEvent: TLevelEvent);
begin
  for var Action in AEvent.Actions do
  begin
    if Action.Kind <> eaRespawn then
      Continue;
    var Point := Default(TRespawnPoint);
    Point.Screen := AEvent.Screen;
    Point.X := Action.CellX;
    Point.Y := Action.CellY;
    CheckRespawnCell(Point);
  end;
end;

function PadsTagged(const APads: TArray<TPadPlacement>;
  const ATag: string): Integer;
begin
  Result := 0;
  for var Pad in APads do
    if Pad.Tag = ATag then
      Inc(Result);
end;

// The rigs of a pad's failing look hang on it as on the pad itself
function AnyFailingLookTagged(const APads: TArray<TPadPlacement>;
  const ACarousels: TArray<TCarousel>; const ATag: string): Boolean;
var
  Carousel: TCarousel;
begin
  for var Pad in APads do
  begin
    var Breaks := TryFindCarousel(ACarousels, Pad.Carousel, Carousel) and
      Carousel.Failing.Breaks;
    if Breaks and (Pad.Tag <> '') and (FailingRigTag(Pad.Tag) = ATag) then
      Exit(True);
  end;
  Result := False;
end;

function AnySpawnTagged(const AEvents: TArray<TLevelEvent>;
  const ATag: string): Boolean;
begin
  for var Event in AEvents do
    for var Action in Event.Actions do
      if (Action.Kind = eaSpawn) and (Action.Spawn.Tag = ATag) then
        Exit(True);
  Result := False;
end;

// The first stop of the path that puts the pad past an edge of its
// screen: the pad would leave the hero's screen without its riders.
// False when there is none.
function TryStopOffScreen(const APad: TPadPlacement;
  out AStop: TPadStop): Boolean;
begin
  for var Stop in APad.Path.Stops do
    if (Stop.X < 0) or (Stop.X + APad.Width > ScreenWidth) or
      (Stop.Y < 0) or (Stop.Y > ScreenHeight) then
    begin
      AStop := Stop;
      Exit(True);
    end;
  Result := False;
end;

// The cells under the pad down to ABottomRow, the pad's own included
function ShaftUnder(const APad: TPadPlacement; ABottomRow: Integer): TPadZone;
begin
  Result.Left := APad.X div TileSize;
  Result.Right := (APad.X + APad.Width - 1) div TileSize;
  Result.Top := APad.Y div TileSize;
  Result.Bottom := ABottomRow;
end;

// A pad that plunges falls straight out of its screen, through anything:
// a path or a group would take it elsewhere meanwhile, a wall under it
// would be fallen through with its riders
procedure TLevel.CheckPadPlunge(const APad: TPadPlacement);
var
  WallCol, WallRow: Integer;
begin
  if not APad.Plunge.Plunges then
    Exit;
  if (APad.Path.Route <> prNone) or (APad.Group <> '') then
    raise ELevelError.CreateFmt(SLevelPadPlungeMoves, [FId, APad.Sprite]);
  var Shaft := ShaftUnder(APad, FGridHeight - 1);
  if TryFindWall(APad.Screen, Shaft, WallCol, WallRow) then
    raise ELevelError.CreateFmt(SLevelPadPlungeWall,
      [FId, APad.Sprite, WallCol, WallRow]);
end;

// A shelf leaves the front by its program: a plunge would drop the deck
// it has just slid out, a rebuild would fly a pad that is in the wall
procedure TLevel.CheckPadShelf(const APad: TPadPlacement);
begin
  if not APad.Shelf.Slides then
    Exit;
  if APad.Plunge.Plunges or (APad.Group <> '') then
    raise ELevelError.CreateFmt(SLevelPadShelfBusy, [FId, APad.Sprite]);
end;

// The room a pad strays in is its screen less the walls of a cell at the
// left, the right and the top. It flies in and out along the row or down
// the column of a point of its zone, between the points across the
// rectangle the zone makes, falls straight down: the rows of the zone are
// kept clear wall to wall, with the room over the deck, and its columns
// from the top of the room to the bottom of the screen.
procedure TLevel.CheckPadStray(const APad: TPadPlacement);
begin
  if not APad.Stray.Strays then
    Exit;
  var Busy := (APad.Path.Route <> prNone) or APad.Plunge.Plunges or
    APad.Shelf.Slides or (APad.Group <> '') or (APad.Carousel <> '');
  if Busy then
    raise ELevelError.CreateFmt(SLevelPadStrayBusy, [FId, APad.Sprite]);

  var Zone := APad.Stray.Zone;
  var InRoom := (Zone.Left >= 1) and (Zone.Top >= 1) and
    (Zone.Left <= Zone.Right) and (Zone.Top <= Zone.Bottom) and
    (Zone.Right * TileSize + APad.Width <= ScreenWidth - TileSize) and
    (Zone.Bottom < ScreenRows);
  if not InRoom then
    raise ELevelError.CreateFmt(SLevelPadStrayOutOfRoom, [FId, APad.Sprite]);

  for var Row := Zone.Top to Zone.Bottom do
    if not RoomClear(APad.Screen, TileSize, (Row - 1) * TileSize,
      ScreenWidth - TileSize, (Row + 1) * TileSize) then
      raise ELevelError.CreateFmt(SLevelPadStrayRowShut,
        [FId, APad.Sprite, Row]);
  for var Col := Zone.Left to Zone.Right do
    if not RoomClear(APad.Screen, Col * TileSize, TileSize,
      Col * TileSize + APad.Width, ScreenHeight) then
      raise ELevelError.CreateFmt(SLevelPadStrayColumnShut,
        [FId, APad.Sprite, Col]);
end;

// A pad off the screen list never shows; two pads with one tag leave a
// dynamic object hung on it to the first of them; a pad that travels off
// its screen leaves its riders in the air
procedure TLevel.CheckPads;
var
  Off: TPadStop;
begin
  for var Pad in FPads do
  begin
    if (Pad.Screen < 1) or (Pad.Screen > FScreenCount) then
      raise ELevelError.CreateFmt(SLevelPadBadScreen,
        [FId, Pad.Sprite, Pad.Screen, FScreenCount]);
    if (Pad.Tag <> '') and (PadsTagged(FPads, Pad.Tag) > 1) then
      raise ELevelError.CreateFmt(SLevelPadTwoTags, [FId, Pad.Tag]);
    if TryStopOffScreen(Pad, Off) then
      raise ELevelError.CreateFmt(SLevelPadStopOff,
        [FId, Pad.Sprite, Off.X, Off.Y]);
    CheckPadPlunge(Pad);
    CheckPadShelf(Pad);
    CheckPadStray(Pad);
    CheckPadDrift(Pad);
  end;
end;

// The pool of a chase sleeps until the game sends a pad of it, which then
// rides the road alone
procedure TLevel.CheckPadDrift(const APad: TPadPlacement);
begin
  if not APad.Drift then
    Exit;
  var Busy := (APad.Path.Route <> prNone) or APad.Plunge.Plunges or
    APad.Shelf.Slides or (APad.Group <> '') or (APad.Carousel <> '') or
    APad.Stray.Strays or APad.Dormant;
  if Busy then
    raise ELevelError.CreateFmt(SLevelPadDriftBusy, [FId, APad.Sprite]);
end;

// The deck of a carousel pad as it starts out, rounded to whole units:
// what reads the places of the pads before the game flies them - the
// checks of the level, an editor - finds it there
procedure TLevel.PlaceCarouselPads;
begin
  for var i := 0 to High(FPads) do
  begin
    var Orbit := OrbitOf(FCarousels, FPads, i);
    if not Orbit.Rides then
      Continue;
    var MiddleX, DeckY: Double;
    Orbit.Place(0, MiddleX, DeckY);
    FPads[i].X := Round(MiddleX - FPads[i].Width / 2);
    FPads[i].Y := Round(DeckY);
  end;
end;

function CarouselsTagged(const ACarousels: TArray<TCarousel>;
  const ATag: string): Integer;
begin
  Result := 0;
  for var Carousel in ACarousels do
    if Carousel.Tag = ATag then
      Inc(Result);
end;

function PadsRiding(const APads: TArray<TPadPlacement>;
  const ATag: string): Integer;
begin
  Result := 0;
  for var Pad in APads do
    if Pad.Carousel = ATag then
      Inc(Result);
end;

// A carousel off the screen list never shows, two with one tag leave a
// pad to the first, one with no pad is a typo of a tag; a pad goes round
// clear of the walls and of the other pads, or its riders go through
// them
procedure TLevel.CheckCarousels;
begin
  for var Carousel in FCarousels do
  begin
    if (Carousel.Screen < 1) or (Carousel.Screen > FScreenCount) then
      raise ELevelError.CreateFmt(SLevelCarouselBadScreen,
        [FId, Carousel.Tag, Carousel.Screen, FScreenCount]);
    if CarouselsTagged(FCarousels, Carousel.Tag) > 1 then
      raise ELevelError.CreateFmt(SLevelCarouselTwoTags, [FId, Carousel.Tag]);
    if PadsRiding(FPads, Carousel.Tag) = 0 then
      raise ELevelError.CreateFmt(SLevelCarouselEmpty, [FId, Carousel.Tag]);
  end;
  for var i := 0 to High(FPads) do
    if FPads[i].Carousel <> '' then
      CheckCarouselPad(i);
  for var Carousel in FCarousels do
    CheckCarouselRoom(Carousel);
end;

procedure TLevel.CheckCarouselPad(AIndex: Integer);
var
  Carousel: TCarousel;
begin
  var Pad := FPads[AIndex];
  var Name := PadRigName(Pad);
  if not TryFindCarousel(FCarousels, Pad.Carousel, Carousel) then
    raise ELevelError.CreateFmt(SLevelCarouselUnknown,
      [FId, Name, Pad.Carousel]);
  if Pad.Screen <> Carousel.Screen then
    raise ELevelError.CreateFmt(SLevelCarouselScreen,
      [FId, Name, Pad.Screen, Carousel.Tag, Carousel.Screen]);
  var Busy := (Pad.Path.Route <> prNone) or Pad.Plunge.Plunges or
    Pad.Shelf.Slides or (Pad.Group <> '');
  if Busy then
    raise ELevelError.CreateFmt(SLevelCarouselBusy, [FId, Name]);

  var Orbit := OrbitOf(FCarousels, FPads, AIndex);
  for var Tick := 0 to LapTicks(Carousel) - 1 do
  begin
    var MiddleX, DeckY: Double;
    Orbit.Place(Tick, MiddleX, DeckY);
    var Left := MiddleX - Pad.Width / 2;
    if not RoomClear(Pad.Screen, Left, DeckY - TileSize, Left + Pad.Width,
      DeckY + TileSize) then
      raise ELevelError.CreateFmt(SLevelCarouselWall,
        [FId, Carousel.Tag, Name, MiddleX, DeckY]);
  end;
end;

// No two pads of the carousel cut into one another's bodies anywhere on
// the lap; touching is no cut
procedure TLevel.CheckCarouselRoom(const ACarousel: TCarousel);
var
  Members: TArray<Integer>;
begin
  Members := [];
  for var i := 0 to High(FPads) do
    if FPads[i].Carousel = ACarousel.Tag then
      Members := Members + [i];
  for var i := 0 to High(Members) - 1 do
    for var j := i + 1 to High(Members) do
      CheckCarouselPair(ACarousel, Members[i], Members[j]);
end;

procedure TLevel.CheckCarouselPair(const ACarousel: TCarousel; AFirst,
  ASecond: Integer);
begin
  var FirstOrbit := OrbitOf(FCarousels, FPads, AFirst);
  var SecondOrbit := OrbitOf(FCarousels, FPads, ASecond);
  var HalfWidths := (FPads[AFirst].Width + FPads[ASecond].Width) / 2;
  for var Tick := 0 to LapTicks(ACarousel) - 1 do
  begin
    var FirstX, FirstY, SecondX, SecondY: Double;
    FirstOrbit.Place(Tick, FirstX, FirstY);
    SecondOrbit.Place(Tick, SecondX, SecondY);
    var Cuts := (Abs(FirstX - SecondX) < HalfWidths) and
      (Abs(FirstY - SecondY) < TileSize);
    if Cuts then
      raise ELevelError.CreateFmt(SLevelCarouselCrowded,
        [FId, ACarousel.Tag, FirstX, FirstY]);
  end;
end;

// The box is on the screen and no point of it, a few units apart and a
// hair inside its edges, lies in a wall
function TLevel.RoomClear(AScreen: Integer; ALeft, ATop, ARight,
  ABottom: Double): Boolean;
const
  ProbeStep = 8;
  ProbeInset = 0.5;
begin
  var OnScreen := (ALeft >= 0) and (ARight <= ScreenWidth) and (ATop >= 0) and
    (ABottom <= ScreenHeight);
  if not OnScreen then
    Exit(False);

  var Across := Ceil((ARight - ALeft) / ProbeStep);
  var Down := Ceil((ABottom - ATop) / ProbeStep);
  for var i := 0 to Across do
    for var j := 0 to Down do
    begin
      var X := ALeft + ProbeInset + (ARight - ALeft - 2 * ProbeInset) * i / Across;
      var Y := ATop + ProbeInset + (ABottom - ATop - 2 * ProbeInset) * j / Down;
      if SolidAtPoint(AScreen, X, Y) then
        Exit(False);
    end;
  Result := True;
end;

procedure TLevel.SeatEntities;
begin
  for var i := 0 to High(FEntities) do
    if FEntities[i].Seat <> '' then
      SeatEntity(FEntities[i]);
end;

// A monster's body is a cell wide: it stands with its middle over the
// middle of the deck where the pad starts out - a carousel's pad
// starts between the units, the place in its placement is rounded
procedure TLevel.SeatEntity(var AEntity: TEntityPlacement);
begin
  var Index := -1;
  for var i := 0 to High(FPads) do
    if FPads[i].Tag = AEntity.Seat then
      Index := i;
  if Index < 0 then
    raise ELevelError.CreateFmt(SLevelEntitySeatUnknown,
      [FId, AEntity.MonsterId, AEntity.Screen, AEntity.Seat]);
  var Pad := FPads[Index];
  if Pad.Screen <> AEntity.Screen then
    raise ELevelError.CreateFmt(SLevelEntitySeatScreen,
      [FId, AEntity.MonsterId, AEntity.Screen, AEntity.Seat, Pad.Screen]);

  var MiddleX: Double := Pad.X + Pad.Width / 2;
  var DeckY: Double := Pad.Y;
  var Orbit := OrbitOf(FCarousels, FPads, Index);
  if Orbit.Rides then
    Orbit.Place(0, MiddleX, DeckY);
  // Over its slot, but where the pad waits: it rides the pad down
  if Orbit.Parked then
    DeckY := PadParkedTop;
  AEntity.SeatLeft := MiddleX - TileSize / 2;
  AEntity.SeatFeet := DeckY;
  AEntity.X := Round(AEntity.SeatLeft / TileSize) + 1;
  AEntity.Y := Round(DeckY / TileSize);
end;

// The pad's cell is a cell of its screen, the whole of it
function FillsCell(const APad: TPadPlacement): Boolean;
begin
  var OnCell := (APad.Width = TileSize) and (APad.X mod TileSize = 0) and
    (APad.Y mod TileSize = 0);
  Result := OnCell and InRange(APad.X, 0, ScreenWidth - TileSize) and
    InRange(APad.Y, 0, ScreenHeight - TileSize);
end;

// The pad's body, a cell deep, cuts into the zone
function CutsZone(const APad: TPadPlacement; const AZone: TPadZone): Boolean;
begin
  Result := (APad.X < (AZone.Right + 1) * TileSize) and
    (APad.X + APad.Width > AZone.Left * TileSize) and
    (APad.Y < (AZone.Bottom + 1) * TileSize) and
    (APad.Y + TileSize > AZone.Top * TileSize);
end;

// A group's pads fly about its zone a cell each: a wall or another pad in
// there would be flown into, a pad on a path would be torn off it. A pad
// of the group may stand outside the zone and fly in with the first
// rebuild - unless it stands in a wall or on one, where no flight starts.
procedure TLevel.CheckPadGroups;
begin
  for var Group in FPadGroups do
    CheckPadGroup(Group);
  for var Pad in FPads do
    if (Pad.Group <> '') and (PadGroupsTagged(FPadGroups, Pad.Group) = 0) then
      raise ELevelError.CreateFmt(SLevelPadGroupUnknown,
        [FId, Pad.Sprite, Pad.Group]);
end;

function TLevel.TryFindWall(AScreen: Integer; const AZone: TPadZone;
  out ACol, ARow: Integer): Boolean;
begin
  ACol := 0;
  ARow := 0;
  var Width := AZone.Right - AZone.Left + 1;
  var Cells := Width * (AZone.Bottom - AZone.Top + 1);
  for var i := 0 to Cells - 1 do
  begin
    ACol := AZone.Left + i mod Width;
    ARow := AZone.Top + i div Width;
    if SolidAt(AScreen, ACol, ARow) then
      Exit(True);
  end;
  Result := False;
end;

// On its screen, three cells or more either way - every third of it
// across and down must hold a pad -, clear of walls, roomy enough for the
// group's far flights
procedure TLevel.CheckPadGroupZone(const AGroup: TPadGroup);
const
  MinZoneCells = 3;
var
  WallCol, WallRow: Integer;
begin
  var Zone := AGroup.Zone;
  var Width := Zone.Right - Zone.Left + 1;
  var Height := Zone.Bottom - Zone.Top + 1;
  var ZoneFits := (Zone.Left >= 0) and (Zone.Right < FGridWidth) and
    (Zone.Top >= 0) and (Zone.Bottom < FGridHeight) and
    (Width >= MinZoneCells) and (Height >= MinZoneCells);
  if not ZoneFits then
    raise ELevelError.CreateFmt(SLevelPadGroupBadZone, [FId, AGroup.Tag]);
  if TryFindWall(AGroup.Screen, Zone, WallCol, WallRow) then
    raise ELevelError.CreateFmt(SLevelPadGroupWall,
      [FId, AGroup.Tag, WallCol, WallRow]);
  var LongestFlight := (Width - 1) + (Height - 1);
  if (AGroup.FarShare > 0) and (AGroup.FarFlight > LongestFlight) then
    raise ELevelError.CreateFmt(SLevelPadGroupFarFlight,
      [FId, AGroup.Tag, AGroup.FarFlight]);
end;

function AnyPlacementTaggedOn(const AEntities: TArray<TEntityPlacement>;
  const ATag: string; AScreen: Integer): Boolean;
begin
  for var Entity in AEntities do
    if (Entity.Tag = ATag) and (Entity.Screen = AScreen) then
      Exit(True);
  Result := False;
end;

// A conductor no entity of the group's screen carries leaves the group
// never rebuilt - whether it flies a lap is the monster's definition,
// which the level does not know; alarm lamps no dynamic object carries
// leave the warning dark
procedure TLevel.CheckPadGroupLinks;
begin
  for var Group in FPadGroups do
  begin
    if (Group.Conductor <> '') and
      not AnyPlacementTaggedOn(FEntities, Group.Conductor, Group.Screen) then
      raise ELevelError.CreateFmt(SLevelPadGroupNoConductor,
        [FId, Group.Tag, Group.Conductor]);
    if (Group.Alarm <> '') and not FDynamics.AnyTagged(Group.Alarm) then
      raise ELevelError.CreateFmt(SLevelPadGroupNoAlarm,
        [FId, Group.Tag, Group.Alarm]);
  end;
end;

// A pad a cell big in a wall, or flush on one
function TLevel.StandsGrounded(const APad: TPadPlacement): Boolean;
begin
  var Col := APad.X div TileSize;
  var Row := APad.Y div TileSize;
  Result := SolidAt(APad.Screen, Col, Row) or
    SolidAt(APad.Screen, Col, Row + 1);
end;

procedure TLevel.CheckPadGroup(const AGroup: TPadGroup);
begin
  if (AGroup.Screen < 1) or (AGroup.Screen > FScreenCount) then
    raise ELevelError.CreateFmt(SLevelPadGroupBadScreen,
      [FId, AGroup.Tag, AGroup.Screen, FScreenCount]);
  if PadGroupsTagged(FPadGroups, AGroup.Tag) > 1 then
    raise ELevelError.CreateFmt(SLevelPadGroupTwoTags, [FId, AGroup.Tag]);
  CheckPadGroupZone(AGroup);

  var Zone := AGroup.Zone;
  var Members := 0;
  for var Pad in FPads do
  begin
    var Member := Pad.Group = AGroup.Tag;
    var Stranger := not Member and (Pad.Screen = AGroup.Screen) and
      CutsZone(Pad, Zone);
    if Stranger then
      raise ELevelError.CreateFmt(SLevelPadGroupStranger,
        [FId, Pad.Sprite, AGroup.Tag]);
    if not Member then
      Continue;
    if (Pad.Screen <> AGroup.Screen) or not FillsCell(Pad) then
      raise ELevelError.CreateFmt(SLevelPadGroupBadCell,
        [FId, Pad.Sprite, AGroup.Tag]);
    if not CutsZone(Pad, Zone) and StandsGrounded(Pad) then
      raise ELevelError.CreateFmt(SLevelPadGroupGrounded,
        [FId, Pad.Sprite, AGroup.Tag]);
    if Pad.Path.Route <> prNone then
      raise ELevelError.CreateFmt(SLevelPadGroupPath,
        [FId, Pad.Sprite, AGroup.Tag]);
    Inc(Members);
  end;

  var Fewest := Max(Max(1, 2 * AGroup.Pairs), AGroup.FarShare);
  var Most := (Zone.Right - Zone.Left + 1) * (Zone.Bottom - Zone.Top + 1);
  if (Members < Fewest) or (Members > Most) then
    raise ELevelError.CreateFmt(SLevelPadGroupBadCount,
      [FId, AGroup.Tag, Members, Fewest, Most]);
end;

// A nailed object off the screen list never shows; a parent tag no
// object, no pad and no monster carries leaves its child nowhere. Typos
// both - they die at load, as the events' do.
procedure TLevel.CheckDynamics;
begin
  for var DynamicObject in FDynamics do
  begin
    var Placement := DynamicObject.Placement;
    if Placement.Parent <> '' then
      CheckDynamicParent(Placement.Parent)
    else
      CheckDynamicScreens(Placement);
  end;
  for var i := 0 to FDynamics.Count - 1 do
    if FDynamics[i].Placement.Parent <> '' then
      CheckCraftAhead(i);
end;

procedure TLevel.CheckCraftAhead(AIndex: Integer);
begin
  var Parent := FDynamics[AIndex].Placement.Parent;
  for var i := AIndex + 1 to FDynamics.Count - 1 do
    if (FDynamics[i] is TCraft) and (FDynamics[i].Placement.Tag = Parent) then
      raise ELevelError.CreateFmt(SLevelDynamicCraftBehind,
        [FId, AIndex + 1, Parent]);
end;

procedure TLevel.CheckDynamicScreens(const APlacement: TDynamicPlacement);
begin
  var Starts := (APlacement.Screen >= 1) and
    (APlacement.Screen <= APlacement.LastScreen);
  if Starts and (APlacement.LastScreen <= FScreenCount) then
    Exit;
  raise ELevelError.CreateFmt(SLevelDynamicBadScreen,
    [FId, APlacement.Screen, APlacement.LastScreen, FScreenCount]);
end;

procedure TLevel.CheckDynamicParent(const ATag: string);
var
  Carried: TArray<Boolean>; // per screen, 0-based
begin
  SetLength(Carried, FScreenCount);
  var Found := False;
  for var Placed in FObjects do
  begin
    if Placed.Tag <> ATag then
      Continue;
    if Carried[Placed.Screen - 1] then
      raise ELevelError.CreateFmt(SLevelDynamicTwoParents,
        [FId, ATag, Placed.Screen]);
    Carried[Placed.Screen - 1] := True;
    Found := True;
  end;

  var OnPad := (PadsTagged(FPads, ATag) > 0) or
    AnyFailingLookTagged(FPads, FCarousels, ATag);
  var OnEntity := AnyPlacementTagged(FEntities, ATag);
  var OnSpawn := AnySpawnTagged(FEvents, ATag);
  var OnCraft := FDynamics.AnyTagged(ATag, TCraft);
  var Kinds := Ord(Found) + Ord(OnPad) + Ord(OnEntity) + Ord(OnSpawn) +
    Ord(OnCraft);
  if Kinds > 1 then
    raise ELevelError.CreateFmt(SLevelDynamicTwoKinds, [FId, ATag]);
  if Kinds = 0 then
    raise ELevelError.CreateFmt(SLevelDynamicNoParent, [FId, ATag]);
  if OnEntity then
    CheckMonsterParent(ATag);
end;

// Placements with one tag on disjoint grades are one monster per
// difficulty; on a shared grade they live together, and a dynamic
// object hung on the tag would follow whichever the field lists first
procedure TLevel.CheckMonsterParent(const ATag: string);
begin
  var Seen: TDifficultyGrades := [];
  for var Entity in FEntities do
  begin
    if Entity.Tag <> ATag then
      Continue;
    if Seen * Entity.Grades <> [] then
      raise ELevelError.CreateFmt(SLevelDynamicTwoMonsters, [FId, ATag]);
    Seen := Seen + Entity.Grades;
  end;
end;

function IsCollisionCell(AChar: Char): Boolean;
begin
  Result := (AChar = CollisionAir) or (AChar = CollisionSolid) or
    (AChar = CollisionDeck);
end;

procedure TLevel.CheckCollisionRow(AScreen, ARow: Integer);
begin
  var Row := FCollision[AScreen - 1][ARow];
  for var i := 1 to Length(Row) do
    if not IsCollisionCell(Row[i]) then
      raise ELevelError.CreateFmt(SLevelBadCollisionChar,
        [FId, AScreen, ARow + 1, i, Row[i]]);
end;

// The body of a deck is the cell it stands for: a bullet is stopped where
// the wall stopped it
function DeckPad(AScreen, ARow, ACol, ACells: Integer): TPadPlacement;
begin
  Result := Default(TPadPlacement);
  Result.Screen := AScreen;
  Result.X := ACol * TileSize;
  Result.Y := ARow * TileSize;
  Result.Width := ACells * TileSize;
  Result.Bullets := pbBlock;
end;

// A run of deck cells in a row is one pad, not a pad a cell
function DecksOfRow(AScreen, ARow: Integer;
  const AText: string): TArray<TPadPlacement>;
begin
  Result := [];
  var Col := 1;
  while Col <= Length(AText) do
  begin
    if AText[Col] <> CollisionDeck then
    begin
      Inc(Col);
      Continue;
    end;
    var First := Col;
    while (Col <= Length(AText)) and (AText[Col] = CollisionDeck) do
      Inc(Col);
    Result := Result + [DeckPad(AScreen, ARow, First - 1, Col - First)];
  end;
end;

procedure TLevel.AddCollisionDecks;
begin
  for var s := 0 to FScreenCount - 1 do
    for var r := 0 to FGridHeight - 1 do
      FPads := FPads + DecksOfRow(s + 1, r, FCollision[s][r]);
end;

function TLevel.SolidAt(AScreen, AX, AY: Integer): Boolean;
begin
  if (AScreen < 1) or (AScreen > FScreenCount) then
    raise ELevelError.CreateFmt(SLevelBadScreen, [AScreen, FScreenCount]);
  if (AX < 0) or (AX >= FGridWidth) or (AY < 0) or (AY >= FGridHeight) then
    Exit(False); // off-grid is air, callers need not clamp

  Result := FCollision[AScreen - 1][AY][AX + 1] = '1'; // string is 1-based
end;

procedure TLevel.EraseRow(AScreen, ARow: Integer);
begin
  if (AScreen < 1) or (AScreen > FScreenCount) then
    raise ELevelError.CreateFmt(SLevelBadScreen, [AScreen, FScreenCount]);
  if (ARow < 0) or (ARow >= FGridHeight) then
    Exit;
  if FErasedRows = nil then
    FErasedRows := TDictionary<TPoint, string>.Create;
  var Key := Point(AScreen, ARow);
  if FErasedRows.ContainsKey(Key) then
    Exit;
  FErasedRows.Add(Key, FCollision[AScreen - 1][ARow]);
  FCollision[AScreen - 1][ARow] := StringOfChar(CollisionAir, FGridWidth);
end;

procedure TLevel.RestoreRows;
begin
  if FErasedRows = nil then
    Exit;
  for var Pair in FErasedRows do
    FCollision[Pair.Key.X - 1][Pair.Key.Y] := Pair.Value;
  FErasedRows.Clear;
end;

function TLevel.SolidAtPoint(AScreen: Integer; AX, AY: Single): Boolean;
begin
  // Trunc rounds toward zero: -0.5 would land in the first column
  if (AX < 0) or (AY < 0) then
    Exit(False);
  Result := SolidAt(AScreen, Trunc(ScreenCols * AX / ScreenWidth),
    Trunc(ScreenRows * AY / ScreenHeight));
end;

procedure TLevel.ParseTiles(const ATiles: TJSONObject);
var
  ScreensArr: TJSONArray;
begin
  ScreensArr := ATiles.GetValue<TJSONArray>('screens');
  FScreenCount := ScreensArr.Count;
  SetLength(FTiles, FScreenCount);
  SetLength(FCollision, FScreenCount);

  for var s := 0 to FScreenCount - 1 do
  begin
    var ScreenObj := ScreensArr.Items[s] as TJSONObject;
    // The tile rows were always measured; the collision layer sneaked
    // past unweighed - and SolidAt reads it by raw char index in the
    // hot path. With the Phase 2 editor WRITING these files, malformed
    // collision must die here, at load, not garbage-read mid-battle.
    var CollArr := ScreenObj.GetValue<TJSONArray>('collision');
    if CollArr.Count <> FGridHeight then
      raise ELevelError.CreateFmt(SLevelBadRowCount,
        [FId, s + 1, CollArr.Count, 'collision', FGridHeight]);
    SetLength(FCollision[s], CollArr.Count);
    for var c := 0 to CollArr.Count - 1 do
    begin
      FCollision[s][c] := CollArr.Items[c].Value;
      if Length(FCollision[s][c]) <> FGridWidth then
        raise ELevelError.CreateFmt(SLevelBadCollision,
          [FId, s + 1, c + 1, Length(FCollision[s][c]), FGridWidth]);
      CheckCollisionRow(s + 1, c);
    end;
    var RowsArr := ScreenObj.GetValue<TJSONArray>('rows');
    if RowsArr.Count <> FGridHeight then
      raise ELevelError.CreateFmt(SLevelBadRowCount,
        [FId, s + 1, RowsArr.Count, 'tile', FGridHeight]);
    SetLength(FTiles[s], RowsArr.Count);

    for var y := 0 to RowsArr.Count - 1 do
    begin
      var Cells := RowsArr.Items[y].Value.Split([',']);
      if Length(Cells) <> FGridWidth then
        raise ELevelError.CreateFmt(SLevelBadRowWidth,
          [FId, s + 1, y + 1, Length(Cells), FGridWidth]);

      SetLength(FTiles[s][y], FGridWidth);
      for var x := 0 to FGridWidth - 1 do
        FTiles[s][y][x] := StrToInt(Cells[x]);
    end;
  end;
end;

procedure TLevel.ParseBackgrounds(const AArr: TJSONArray);
begin
  SetLength(FBackgrounds, AArr.Count);
  for var i := 0 to AArr.Count - 1 do
  begin
    var Obj := AArr.Items[i] as TJSONObject;
    FBackgrounds[i].FromScreen := Obj.GetValue<Integer>('fromScreen');
    FBackgrounds[i].Image := Obj.GetValue<string>('image');
    FBackgrounds[i].Tint := ReadTint(Obj, FBackgrounds[i].Image);
  end;
end;

// Absent section = a level of tiles alone. An object off the screen
// list would never show and a width of zero would draw nothing - both
// are typos, and they die at load.
procedure TLevel.ParseObjects(const AArr: TJSONArray);
begin
  FObjects := [];
  if AArr = nil then
    Exit;

  for var Item in AArr do
  begin
    var Obj := Item as TJSONObject;
    var Placed: TLevelObject;
    Placed.Sprite := Obj.GetValue<string>('sprite');
    Placed.Screen := Obj.GetValue<Integer>('screen');
    Placed.X := Obj.GetValue<Integer>('x');
    Placed.Y := Obj.GetValue<Integer>('y');
    Placed.Width := Obj.GetValue<Integer>('width');
    Placed.Tint := ReadTint(Obj, Placed.Sprite);
    Placed.Tag := Obj.GetValue<string>('tag', '');
    Placed.Belt := Obj.GetValue<Boolean>('belt', False);

    if (Placed.Screen < 1) or (Placed.Screen > FScreenCount) then
      raise ELevelError.CreateFmt(SLevelObjectBadScreen,
        [FId, Placed.Sprite, Placed.Screen, FScreenCount]);
    if Placed.Width <= 0 then
      raise ELevelError.CreateFmt(SLevelObjectBadWidth,
        [FId, Placed.Sprite, Placed.Width]);

    FObjects := FObjects + [Placed];
  end;
end;

// Reads one optional 'overrides' object; captures nothing - a free
// function per the canon, keeping ParseEntities a table of contents.
procedure ReadOverrides(const AObj: TJSONObject;
  var AOut: TEntityOverrides);
begin
  AOut := Default(TEntityOverrides);
  var Ov := AObj.GetValue<TJSONObject>('overrides', nil);
  if Ov = nil then
    Exit;

  AOut.HasDirection := Ov.TryGetValue<Integer>('direction', AOut.Direction);
  AOut.HasSpeed := Ov.TryGetValue<Integer>('speed', AOut.Speed);
  AOut.HasLives := Ov.TryGetValue<Integer>('lives', AOut.Lives);
  AOut.HasCanShoot := Ov.TryGetValue<Boolean>('canShoot', AOut.CanShoot);
  AOut.HasFireOffset := Ov.TryGetValue<Integer>('fireOffset', AOut.FireOffset);
end;

// AOwner names whose triggers they are, in the errors
procedure ReadFinale(const ATriggersObj: TJSONObject;
  const ALevelId, AOwner: string; var AOut: TEntityTriggers);
begin
  var FinaleObj := ATriggersObj.GetValue<TJSONObject>('finale', nil);
  AOut.HasFinale := FinaleObj <> nil;
  if not AOut.HasFinale then
    Exit;
  if not AOut.HasGravelBoss then
    raise ELevelError.CreateFmt(SLevelFinaleNoTrial, [ALevelId, AOwner]);
  AOut.Finale.MonsterId := FinaleObj.GetValue<string>('monster', '');
  if AOut.Finale.MonsterId = '' then
    raise ELevelError.CreateFmt(SLevelFinaleNoMonster, [ALevelId, AOwner]);
  if not TryReadDifficultyValue(FinaleObj, 'count', AOut.Finale.Count) then
    raise ELevelError.CreateFmt(SLevelFinaleBadCount, [ALevelId, AOwner]);
  for var Grade := Low(TDifficulty) to High(TDifficulty) do
    if AOut.Finale.Count.ForGrade(Grade) <= 0 then
      raise ELevelError.CreateFmt(SLevelFinaleBadCount, [ALevelId, AOwner]);
  AOut.Finale.Alive := FinaleObj.GetValue<Integer>('alive', 0);
  if AOut.Finale.Alive <= 0 then
    raise ELevelError.CreateFmt(SLevelFinaleBadAlive,
      [ALevelId, AOwner, AOut.Finale.Alive]);
end;

procedure ReadTriggers(const AObj: TJSONObject; const ALevelId,
  AOwner: string; var AOut: TEntityTriggers);
begin
  AOut := Default(TEntityTriggers);
  // Not 'Tr' - that name now belongs to the dictionary lookup of
  // Localization, and a shadow here would be a mine for the reader
  var TriggersObj := AObj.GetValue<TJSONObject>('triggers', nil);
  if TriggersObj = nil then
    Exit;

  AOut.BigMessage := ReadLocalizedText(TriggersObj, 'bigMessage');
  AOut.SmallMessage := ReadLocalizedText(TriggersObj, 'smallMessage');
  AOut.HintText := ReadLocalizedText(TriggersObj, 'hintText');
  AOut.ChangeMusic := TriggersObj.GetValue<string>('changeMusic', '');
  AOut.HasHeroX := TriggersObj.TryGetValue<Integer>('heroX', AOut.HeroX);
  AOut.HasHeroY := TriggersObj.TryGetValue<Integer>('heroY', AOut.HeroY);
  AOut.HasGravelBoss :=
    TryReadDifficultyValue(TriggersObj, 'gravelBoss', AOut.GravelBatch);
  ReadFinale(TriggersObj, ALevelId, AOwner, AOut);
end;

// An entity on a seat is placed by it: SeatEntities puts its cell
procedure ReadEntityCell(const AObj: TJSONObject; const ALevelId: string;
  var AEntity: TEntityPlacement);
begin
  AEntity.X := 0;
  AEntity.Y := 0;
  AEntity.SeatLeft := 0;
  AEntity.SeatFeet := 0;
  AEntity.ShiftX := 0;
  if AEntity.Seat = '' then
  begin
    AEntity.X := AObj.GetValue<Integer>('x');
    AEntity.Y := AObj.GetValue<Integer>('y');
    AEntity.ShiftX := AObj.GetValue<Integer>('shiftX', 0);
    Exit;
  end;
  var Placed := (AObj.GetValue('x') <> nil) or (AObj.GetValue('y') <> nil) or
    (AObj.GetValue('shiftX') <> nil);
  if Placed then
    raise ELevelError.CreateFmt(SLevelEntitySeatPlaced,
      [ALevelId, AEntity.MonsterId, AEntity.Screen, AEntity.Seat]);
end;

procedure TLevel.ParseEntities(const AArr: TJSONArray);
begin
  SetLength(FEntities, AArr.Count);
  for var i := 0 to AArr.Count - 1 do
  begin
    var Obj := AArr.Items[i] as TJSONObject;
    FEntities[i].MonsterId := Obj.GetValue<string>('monsterId');
    FEntities[i].Screen := Obj.GetValue<Integer>('screen');
    FEntities[i].Seat := Obj.GetValue<string>('seat', '');
    ReadEntityCell(Obj, FId, FEntities[i]);
    FEntities[i].SpriteList := Obj.GetValue<string>('spriteList', '');
    FEntities[i].Grades := ParseGrades(
      Obj.GetValue<TJSONArray>('difficulty', nil), FEntities[i].MonsterId);
    ReadOverrides(Obj, FEntities[i].Overrides);
    ReadTriggers(Obj, FId, EntityRigName(FEntities[i]), FEntities[i].Triggers);
    FEntities[i].Tag := Obj.GetValue<string>('tag', '');
    FEntities[i].Rigs := ReadRigNames(Obj, FId, EntityRigName(FEntities[i]));
  end;
end;

procedure TLevel.ParseScreenTriggers(const AArr: TJSONArray);
begin
  if AArr = nil then
    Exit;
  SetLength(FScreenTriggers, AArr.Count);
  for var i := 0 to AArr.Count - 1 do
  begin
    var Obj := AArr.Items[i] as TJSONObject;
    FScreenTriggers[i].Screen := Obj.GetValue<Integer>('screen');
    FScreenTriggers[i].Grades := ParseGrades(
      Obj.GetValue<TJSONArray>('difficulty', nil), 'screenTriggers');
    ReadTriggers(Obj, FId,
      Format('the triggers of screen %d', [FScreenTriggers[i].Screen]),
      FScreenTriggers[i].Triggers);
  end;
end;

end.
