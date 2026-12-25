{
  Pads.World - the level's pads (Levels.Pads) in play: where each one
  stands, what its deck carries, what its body stops, and its picture.

  The world keeps no riders. The hero and the monsters ask it for the
  deck under their feet, for the deck that stood under them a tick ago
  and carries them along, and for the deck their feet came down onto in
  a tick; the grid of 2008 goes on answering everything else. On a
  screen without pads every answer is nil or False, so the old rules
  stand alone there.

  A pad travels its path in the open, eased in and out of every stop.
  Only the pads of the hero's screen go on: a screen left behind holds
  still with whatever lies on its pads, as its monsters do. The bob and
  the sag under a landing are the pad's Lift - drawn, not felt: a pad
  standing still keeps its deck on the line the level file puts it on,
  where the 2008 wall probes, which count rows from the feet, read the
  right row. A path that climbs takes its riders between the rows: keep
  it clear of the grid's walls. The Lift is drawn in fractions of a unit,
  the bob between ticks too - a sway of a unit and a half in whole units
  would jerk from one to the next. The sag stays on the tick, where the
  lamps hung on the pad read it. The riders are drawn with the Lift of
  their deck. A pad on the move is drawn the same way: where it stands in
  fractions of a unit, and between the ticks on its way from where it
  stood a tick ago (Glide) - a slow pad drawn in whole units on the tick
  would step from one to the next. Its riders take the Glide across, and
  the Lift carries it down; its lamps take it from the game.

  A blow - the boss's ram - knocks a pad off its place: a cell along the
  blow, or as far as the walls, the other pads and the caller's fence -
  the boss's lap - let it. Out in a few ticks, rocking, held while the
  boss lies stunned, home by the time he flies again. The riders go with
  it as with a path, and the room over the deck is kept clear of walls
  for them. A pad on a path only rocks, and so does every pad of a screen
  whose group is being rebuilt.

  A rebuild flies the pads of a group to a new formation inside its zone
  (Pads.Formations throws and judges it, Pads.Flights plans the flights).
  It is asked for and starts on the group's screen once no pad of the
  group is knocked; the pads the caller says are loaded stay in front,
  and every pad sets off no sooner than the caller lets it. A pad of the
  group the level file puts outside the zone flies in with the first
  rebuild. Out there a flight minds more than the pads: the walls, the
  ground it would skim, and what the caller says flies there. A
  pad flown into the depth behind the others is neither a floor nor a
  body until it comes out on its cell: what stands on it falls. A flying
  pad does not bob; it takes up the bob again on its cell, in step with
  the ripple where it lands. In the depth a pad is smaller and darker,
  and so is what hangs on it: the game passes DeepScale, DeepTone and
  the pad's Middle on to the dynamic objects, and draws the two layers
  of pads apart, each with its own rig. Until the last pad lands, asking
  again does nothing. What a rebuild sounds like the world only tells -
  a corner turned, a pair docked, a tick each - and the game voices.

  A restore is a rebuild flown the other way: every pad of the group
  back to the place the level file gives it, at the calm pace of
  Pads.Flights. Nothing is thrown or judged; a pad on its place already
  stays there, and the rest fly round it.

  A pad that plunges (Pads.Plunge counts its cycle) is told when the
  hero stands on it - the one thing a rider tells a pad. It falls under
  him as a path would take it: the deck goes, the rider with it, out of
  the screen and past the line where the game takes a faller out of the
  pit. No wall stops it - the level keeps the shaft under it clear. It
  climbs back as a floor, and carries up whoever lands on it. Its twitch
  is drawn with the sag, not felt.

  A shelf (Pads.Shelf counts its cycle) slides into the wall behind it
  and out again. It goes nowhere: its deck stays on its line, and while
  the shelf is not out all the way it is neither a floor nor a body, as
  a pad flown into the depth - what stands on it falls. The slide is
  drawn as that depth is, at the shelf's own size and light, its picture
  sinking as the level file says. A shelf does not sag: it is bolted to
  its rails. What hangs on it is the wall's and stays in front. The
  monsters ask for their deck every tick and fall by themselves; the
  hero, who asks nothing while he stands, asks DeckWithdrawn. The tick
  its latch catches the world tells, as a rebuild's sounds, and the game
  voices.

  The shelves of a bank are told together (TellBank): to go into the
  wall, to come out, to run another program. They are told in an order,
  one a step after another, so a bank wakes up the room as a wave and
  its latches rattle rather than bang; the program adds a wait of its
  own - every other shelf of an alternation waits out a turn, every
  shelf of a blink a time the dice give it. A told shelf keeps to its
  run until its moment comes.

  The pads of a parked group wait above the screen, each over its place,
  from the start and after every rewind. A restore flies them in.

  A pad on a carousel (Levels.Carousels) goes round its track at an even
  pace, from the place the carousel gives it at the start of its clock:
  its path is the track, and the riders go with it as with any path. It
  travels, so a ram only rocks it.

  The pads of a parked carousel wait above the screen, each over its slot,
  from the start and after every rewind. A fly-in brings them straight
  down to their slots, their jets flat out; on its slot a pad stands still
  until the last of them is down, then the carousel turns, its clock
  speeding up from a standstill.

  A turning carousel may break: its clock runs down to a standstill, and
  then its pads, one after another in an order the dice give, become pads
  that plunge where they stand, in the picture of their failing look. The
  rigs of a pad hang on its tag, those of its failing look on a tag of
  their own (Levels.Carousels): the game asks which a tag is, and lights
  the ones that fit the pad as it is now. A carousel not yet in the room -
  parked, or coming down - does not break.

  A pad that strays (Pads.Stray counts its cycle) waits out of sight
  until its flock is let go; then its cycle puts it, as a path would,
  and the riders go with it. Out of the room it is neither a floor nor a
  body, as a pad flown into the depth: what stands on it falls. It
  travels, so a ram only rocks it. Its twitch is drawn with the sag.

  The shelves of a bank may be told a few at a time: as many as the event
  says, as the dice pick them. Asked where a medkit may come down, the
  bank names a shelf meant to stand out - told to come out, or never told
  and held out by the level file - when it has one.

  A dormant pad is not there until a scene wakes it: neither a floor nor
  a body, as a pad in the depth, and not drawn at all. Awake, the scene
  may fly it straight to a place of its screen (FlyTo); it stays there.
  A pad the game puts to sleep (Doze) is gone the same way - a wreck of
  the game's own flies off in its picture - until a rewind gives it back
  as the level file has it. A stowed pad is dormant the same way until
  the game itself wakes it.

  A pad that drifts sleeps in the pool of a chase until the game sends it
  in from beyond the right edge (SetAdrift). From then on it goes left by
  the road's way every tick it is on the hero's screen, and the riders go
  with it as with any path; once wholly past the left edge it is let go -
  asleep again, back in the pool. It travels, so a ram only rocks it.

  The game may carry any pad across by hand (Carry), a tick at a time, as
  the road carries a drifter: the riders go with it - the road of the
  chase running out is one. It may carry it up and down as well: the
  barges of the air fight fly so. It may heel it too (Heel), a tick at a
  time - a knocked barge lists. The heel is drawn, not felt: the deck
  stays level, but a rider is drawn on the listing picture (HeelLift) and
  slides down it, the steeper the faster (RiderSlide).

  The world is born with the level; a restart rewinds it, the dice of the
  rebuilds new for the new try.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Pads.World;
{$I ..\..\Moon2D.inc}

interface

uses
  System.Generics.Collections,
  Sdl2.Core, Render.Sprites, Render.Brush, Levels.Pads, Levels.Defs,
  Levels.Dynamics, Pads.Formations, Pads.Flights, Pads.Plunge, Pads.Shelf,
  Pads.Stray, Pads.Swing, Levels.Carousels;

const
  // A pad all the way into the depth: its size and its light
  DeepScale = 0.85;
  DeepTone = 0.6;

type
  // The point is shut to a knocked pad, besides the walls
  TPadFence = reference to function(AX, AY: Single): Boolean;

  // A body that struck: its corners a step on, where the walls stopped
  // it - a pad holding one is struck; the way it went, a unit vector; the
  // ticks the struck pad stays out
  TPadBlow = record
    Left, Top, Right, Bottom: Single;
    WayX, WayY: Single;
    Ticks: Integer;
  end;

  // A pad on a carousel: going round it, waiting above the screen, coming
  // down to its slot, standing on the slot until the rest are down, its
  // clock running down to a standstill after a break
  TOrbitPhase = (opTurning, opParked, opLanding, opOnSlot, opHalting);

  // What a pad of a carousel that may break becomes: its picture and the
  // way it plunges. Breaks is False for any other pad.
  TPadFailLook = record
    Breaks: Boolean;
    Texture: PSdlTexture;
    Plunge: TPadPlunge;
  end;

  TPad = class
  private
    FPlacement: TPadPlacement;
    FTexture: PSdlTexture;
    FPictureHeight: Integer;
    FBodyDepth: Integer;
    // The path as one cycle: from every stop to the next, the last back
    // to the first
    FStops: TArray<TPadStop>;
    FLegTicks: TArray<Integer>;
    FPauseTicks: Integer;
    FCycleTicks: Integer;
    FClock: Integer; // ticks this pad has lived on the hero's screen
    FPathLeft, FPathTop: Double; // where the path puts the pad
    // The knock: off the path by From at the blow - a pad struck again
    // before it is home - and by To at its farthest; the ticks since the
    // blow, NoKnock when there is none
    FKnockFromX, FKnockFromY: Double;
    FKnockToX, FKnockToY: Double;
    FKnockClock: Integer;
    FKnockTicks: Integer;
    FSwing: TPadSwing;
    FLeft, FTop: Double;
    FPrevLeft, FPrevTop: Double;
    FSag, FSagSpeed: Double; // units down, units a tick
    // The rebuild's flight, and its ticks since the start; NoFlight when
    // the pad is not in one
    FFlight: TPadFlight;
    FFlightClock: Integer;
    // The bob: the place across its ripple counts from, and how much of
    // it a flight has left - 0 in the air, 1 on the cell
    FBobX: Double;
    FBobShare: Double;
    FTurnedCorner: Boolean;
    FLanded: Boolean;
    FLatched: Boolean;
    FPlunge: TPlungeCycle;
    FShelf: TShelfCycle;
    FOrbit: TCarouselOrbit;
    FOrbitPhase: TOrbitPhase;
    // Ticks on the hero's screen since the carousel started to turn, and
    // since the fly-in
    FOrbitClock: Integer;
    FLandingClock: Integer;
    FLanding: TCarouselLanding;
    // The halt: the turning ticks it began at, its length, and the ticks
    // into it
    FHaltFrom: Integer;
    FHaltTicks: Integer;
    FHaltClock: Integer;
    FFailLook: TPadFailLook;
    FFailed: Boolean;
    FStray: TStrayCycle;
    // Degrees clockwise the caller heels it, this tick and the last
    FHeel, FLastHeel: Double;
    // The tick of the clock the pad breaks at; NoBreak when it is not to
    FBreakAt: Integer;
    FWasBehind: Boolean;
    // All the way into the depth, as the pad looks there
    FDeep: TPadDeepLook;
    // What an event told the shelf, and the tick of the clock it takes it
    // up at; NoCommand when it is told nothing
    FShelfCommand: TShelfCommand;
    FShelfCommandAt: Integer;
    FShelfTold: Boolean;
    FDormant: Boolean;
    // A pad of a chase that flies in to its place: how far from it it set
    // off, the ticks the way takes and the ticks of it so far
    FComeFrom: TSdlFPoint;
    FComeTicks: Integer;
    FComeClock: Integer;
    procedure BuildCycle;
    procedure PlaceOnPath;
    procedure PlaceOnOrbit;
    procedure RewindOrbit;
    procedure TickOrbit;
    procedure Fail;
    procedure TickFlight;
    procedure TickBob;
    procedure TickSag;
    procedure TickKnock;
    procedure KnockOffset(out AX, AY: Double);
    function ComeShare: Double;
    function Coming: Boolean;
    function PictureAngle(AAlpha: Single): Double;
    function Tilt(AAlpha: Single): Double;
    function GetRight: Double;
  public
    // AOrbit - the pad's way round its carousel; one that does not ride
    // for a pad on none. AFailLook - what it becomes when its carousel
    // breaks.
    constructor Create(const APlacement: TPadPlacement; ATexture: PSdlTexture;
      const AOrbit: TCarouselOrbit; const AFailLook: TPadFailLook);
    // The deck spans some of ALeft..ARight, edges included
    function DeckSpans(ALeft, ARight: Double): Boolean;
    // The same for the deck as it stood a tick ago
    function DeckSpannedBefore(ALeft, ARight: Double): Boolean;
    // The point lies in the body: the deck's width across, as far down
    // as the picture goes - half a cell at the least, a cell at the most
    function BodyHolds(AX, AY: Single): Boolean;
    // The body as a box, in screen units
    function Body: TSdlFRect;
    // A step of the path; AOnView - the pad is on the hero's screen,
    // AHeroAboard - he stands on its deck, ABeltWay - how far the road of
    // a chase went this tick, below 0 to the left: a pad adrift goes as far
    procedure Tick(AOnView, AHeroAboard: Boolean; ABeltWay: Double = 0);
    procedure Rewind;
    // A shelf takes up ACommand ADelayTicks after the next tick of its
    // clock; a command told before replaces one that has not come yet
    procedure TellShelf(const ACommand: TShelfCommand; ADelayTicks: Integer);
    // The pad waits with its deck at ATop, over its place: above the
    // screen, until a restore flies it in
    procedure Park(ATop: Double);
    // A pad of a parked carousel sets off down to its slot; nothing for any
    // other
    procedure Land;
    // A pad on its slot starts round the track; nothing for any other
    procedure StartTurning;
    // A pad of a turning carousel: its clock runs down to a standstill
    // over AHaltTicks, and AFailTicks after the next tick the pad becomes
    // one that plunges. Nothing for a pad on no carousel, or one of a
    // carousel not yet in the room.
    procedure BreakDown(AHaltTicks, AFailTicks: Integer);
    // A pad that strays is let go with its flock, its dice seeded with
    // ASeed; nothing for any other
    procedure Launch(ASeed: Cardinal);
    // A pad that strays is sent away with its flock; nothing for any other
    procedure Dismiss;
    // Something has landed on the deck at ASpeed units a tick: the pad
    // gives under it and springs back; a shelf does not, nor a pad with no
    // picture - the art of the level under it would stand still while the
    // riders sank into it
    procedure Press(ASpeed: Double);
    // The hero stands on the deck this tick: a pad that plunges starts
    // to give way
    procedure Tread;
    // A blow: the pad goes ADX, ADY from where it stands and is back on
    // its path ATicks later
    procedure Knock(ADX, ADY: Double; ATicks: Integer);
    function Travels: Boolean;
    function Knocked: Boolean;
    // A blast at AHeart: the pad is thrown away from it and swings about
    // its place, its riders with it. Knocked till it hangs still
    procedure SwingFrom(const AHeart: TSdlFPoint);
    // The pad flies AFlight, its ticks counted from now
    procedure Fly(const AFlight: TPadFlight);
    // A dormant pad is there from now on
    procedure Wake;
    // The pad is gone from now on, as a dormant one, until a rewind
    procedure Doze;
    // A pad of a chase's pool is there from now on at AX, AY (its top-left
    // corner) and rides the road; nothing for one that does not drift
    procedure SetAdrift(AX, AY: Double);
    // The pad is carried AWay across this tick, below 0 to the left, its
    // riders with it - as the road carries a drifter; told before the tick
    procedure Carry(AWay: Double); overload;
    // The same, across and down - below 0 up
    procedure Carry(AWayX, AWayY: Double); overload;
    // Heeled ADegrees clockwise this tick, drawn about its middle; 0
    // after a rewind or a wake
    procedure Heel(ADegrees: Double);
    function HeelAt(AAlpha: Single): Double;
    // How far under the level deck the heeled picture's top is AX across,
    // AAlpha of the way from the last tick to this one: where a rider
    // standing there is drawn
    function HeelLift(AX: Double; AAlpha: Single): Double;
    // How far under its place the picture's top is AX across, all that
    // moves the picture and not the pad counted: the bob, the sag, the dip,
    // the heel and the rock of a blow
    function Sway(AX: Double; AAlpha: Single): Double;
    // Units a tick the heel slides a rider across, toward the low end
    function RiderSlide: Double;
    // The same, but it flies in to AX, AY from AFrom off its place - from
    // any side - over ATicks, its jets hard, and comes to rest on its place
    // at the road's pace: its place rides the road all the while
    procedure SetAdriftComing(AX, AY: Double; const AFrom: TSdlFPoint;
      ATicks: Integer);
    // The pad flies straight to AX, AY (its top-left corner) over ATicks
    // and stays there; 0 ticks - it is there at once, and whatever stood
    // on it is left in the air
    procedure FlyTo(AX, AY: Double; ATicks: Integer);
    // The same, the way AEase shapes it
    procedure FlyEased(AX, AY: Double; ATicks: Integer; AEase: TMotionEase);
    function Flying: Boolean;
    // In no flight, or its flight is over
    function Settled: Boolean;
    // The pad works its jets hard: from a moment before it leaves its
    // place in a flight until it is on its cell. The moment before is
    // the tell of the pad about to go.
    function Thrusting: Boolean;
    // How hard the pad works its jets, 0..1: flat out while Thrusting or
    // coming down to its slot; a pad that plunges, as its cycle says; else
    // at rest. A shelf has no jets: 1 is its warning that it is about to
    // slide in.
    function Effort: Single;
    // The two stand flush side by side where their paths or flights put
    // them
    function FlushWith(const AOther: TPad): Boolean;
    // A shelf meant to stand out: told to come out, or never told and held
    // out by the level file - or one that runs the level file's program
    function MeantOut: Boolean;
    // In the depth behind the others, a shelf not out all the way, or a
    // pad still dormant: neither a floor nor a body
    function Behind: Boolean;
    // 0 in front .. 1 all the way into the depth, eased; AAlpha as Lift's
    function Depth(AAlpha: Single): Double;
    // The same for what hangs on the pad: a flight takes it along, a
    // shelf slides in without it
    function RigDepth(AAlpha: Single): Double;
    // The middle of the picture, from its top-left corner: the point the
    // pad shrinks about in the depth
    function Middle: TSdlFPoint;
    // The body moved ADX, ADY from where it stands now would not cut into
    // AOther's; touching is no cut
    function ClearOf(const AOther: TPad; ADX, ADY: Double): Boolean;
    // Units down from the deck's whole unit the pad is drawn at: the
    // fraction of a unit the deck stands past it, the sag and the twitch
    // of this tick, and the bob and the Glide AAlpha of the way from the
    // last tick to this one
    function Lift(AAlpha: Single): Double;
    // How far from where it stands the pad is drawn AAlpha of the way from
    // the last tick to this one: back toward where it stood a tick ago, all
    // the way at 0, none at 1
    function Glide(AAlpha: Single): TSdlFPoint;
    // How far the pad went across this tick
    function MotionX: Double;
    procedure Draw(const ASprites: TSpriteRenderer; AAlpha: Single);

    property Screen: Integer read FPlacement.Screen;
    property Tag: string read FPlacement.Tag;
    // Not there until a scene wakes it
    property Dormant: Boolean read FDormant;
    // Of a chase's pool: asleep in it, or sent and riding the road
    property Drifts: Boolean read FPlacement.Drift;
    // Its picture as the level file names it, nil for none, and its height
    // in units - the width is the placement's
    property Texture: PSdlTexture read FTexture;
    property PictureHeight: Integer read FPictureHeight;
    property Bullets: TPadBullets read FPlacement.Bullets;
    property Group: string read FPlacement.Group;
    property Placement: TPadPlacement read FPlacement;
    // Of a pad on a carousel; opTurning for a pad on none
    property OrbitPhase: TOrbitPhase read FOrbitPhase;
    // Its carousel has broken and the pad plunges now, in its failing look
    property Failed: Boolean read FFailed;
    // It has a failing look: a pad of a carousel that may break
    property CanFail: Boolean read FFailLook.Breaks;
    // Where the path or the flight puts the pad, the knock left out
    property HomeLeft: Double read FPathLeft;
    property HomeTop: Double read FPathTop;
    // Behind a tick ago
    property WasBehind: Boolean read FWasBehind;
    // One tick only: a flight in front came onto its corner; a flight
    // ended on its cell
    property TurnedCorner: Boolean read FTurnedCorner;
    property Landed: Boolean read FLanded;
    // One tick only: a shelf came out all the way
    property Latched: Boolean read FLatched;
    property Left: Double read FLeft;
    property Right: Double read GetRight;
    // The deck: the feet line of whatever stands on the pad
    property Top: Double read FTop;
    property PrevTop: Double read FPrevTop;
  end;

  // The pad carries a rider the rebuild must not take into the depth
  TPadLoad = reference to function(const APad: TPad): Boolean;

  // Ticks after the start of a rebuild before which the pad on ACell
  // stays home
  TPadRelease = reference to function(const ACell: TPadCell): Integer;

  // Something of the caller's would cut into a pad's body, its top-left
  // corner at AX, AY, at the tick of a rebuild
  TPadTraffic = reference to function(ATick: Integer; AX, AY: Double): Boolean;

  // A rebuild as it is asked for, until it starts
  TRebuildAsk = record
    Group: string; // '' when none is asked for
    Load: TPadLoad;
    Release: TPadRelease;
    Traffic: TPadTraffic;
    // Back to the level file's places, not to a new formation, at Pace
    Restore: Boolean;
    Pace: TFlightPace;
  end;

  // The pads gone into the depth, at whatever depth, and the rest
  TPadLayer = (plDeep, plFront);

  TPadWorld = class
  private
    FSprites: TSpriteRenderer;
    FLevel: TLevel;
    FPads: TObjectList<TPad>;
    FReach: TJumpReach;
    FDice: TXorShift;
    FAsked: TRebuildAsk;
    FFlyingGroup: string; // the group being rebuilt, '' when none
    FCornerTurned: Boolean;
    FPairDocked: Boolean;
    FShelfLatched: Boolean;
    function PadStruck(AScreen: Integer; const ABlow: TPadBlow): TPad;
    function RowShut(AScreen: Integer; ALeft, ARight, AY: Double;
      const AFence: TPadFence): Boolean;
    function RoomFor(const APad: TPad; ADX, ADY: Double;
      const AFence: TPadFence): Boolean;
    function GroundShut(AScreen: Integer; AX, AY: Double): Boolean;
    function FlightBarOf(const AGroup: TPadGroup): TFlightBar;
    procedure TakeAsk(const AAsk: TRebuildAsk);
    function BriefOf(const AGroup: TPadGroup;
      const AMembers: TArray<TPad>): TFlightBrief;
    function TryPlanRestore(const AGroup: TPadGroup;
      const AMembers: TArray<TPad>; out AFlights: TPadFlights): Boolean;
    function GroupFlying(const ATag: string): Boolean;
    function FlyingOn(AScreen: Integer): Boolean;
    function MembersOf(const ATag: string): TArray<TPad>;
    function StillSpans(const AGroup: TPadGroup): TPadSpans;
    procedure HearFlights;
    procedure HearShelves;
    function DocksBeside(const APad: TPad): Boolean;
    procedure StartAskedRebuild(AScreen: Integer);
    procedure StartRebuild(const AGroup: TPadGroup);
    function TryPlanRebuild(const AGroup: TPadGroup;
      const AMembers: TArray<TPad>; out AFlights: TPadFlights): Boolean;
    procedure ParkGroups;
    function RidersOf(const ACarousel: string): TArray<TPad>;
    function Shuffled(const APads: TArray<TPad>): TArray<TPad>;
    procedure TurnLandedCarousels;
    procedure LetGoPastLeft;
    function BankOf(const ABank: string): TArray<TPad>;
    function OrderedBank(const ABank: string; AOrder: TBankOrder;
      AHeroX: Double): TArray<TPad>;
    function Picked(const AShelves: TArray<TPad>; ACount: Integer): TArray<TPad>;
    function ProgramWait(const APad: TPad; AIndex: Integer;
      const ACommand: TShelfCommand): Integer;
  public
    // ACache is the level's object art; it and ALevel must outlive the
    // world. A picture the cache lacks raises here, at level load.
    // AReach - how far the hero jumps, for the judge of a formation;
    // ASeed - the dice of the rebuilds.
    constructor Create(const ASprites: TSpriteRenderer;
      const ACache: TSpriteCache; const ALevel: TLevel;
      const AReach: TJumpReach; ASeed: Cardinal);
    destructor Destroy; override;

    // Before the riders move: a rebuild asked for may start, the pads of
    // AScreen go on along their paths and flights, the pads adrift ABeltWay
    // with the road of a chase, and those past the left edge are let go.
    // AHeroDeck - the pad the hero stands on, nil when none.
    procedure Tick(AScreen: Integer; const AHeroDeck: TPad;
      ABeltWay: Double = 0);
    // Back to where the level file puts them, no rebuild asked for or
    // flying; ASeed - the dice of the new try
    procedure Rewind(ASeed: Cardinal);
    // The pads of the group tagged AGroup fly to a new formation, on its
    // screen once none of them is knocked; a pad ALoad says is loaded
    // stays in front, a pad sets off no sooner than ARelease says - nil:
    // all at the start; out of the zone a pad in front keeps clear of
    // ATraffic - nil: of the walls alone. Nothing while a rebuild is asked
    // for or flying.
    procedure RequestRebuild(const AGroup: string; const ALoad: TPadLoad;
      const ARelease: TPadRelease; const ATraffic: TPadTraffic);
    // The pads of the group tagged AGroup fly back to where the level
    // file puts them, each to its own place, at APace; asked for and
    // started as a rebuild is, ALoad and ARelease as a rebuild's. A plan
    // that finds a pad no way flies nothing: ask again.
    procedure RequestRestore(const AGroup: string; const ALoad: TPadLoad;
      const ARelease: TPadRelease; const APace: TFlightPace);
    // The shelves of the bank ABank, or as many of them as ATelling picks,
    // take up ACommand in its order, a step apart; AHeroX - the middle of
    // the hero, for the order from the farthest to him
    procedure TellBank(const ABank: string; const ACommand: TShelfCommand;
      const ATelling: TBankTelling; AHeroX: Double);
    // The middle across of one shelf of the bank ABank, as the dice pick
    // it - one meant to stand out, when the bank has any. False when the
    // bank has none at all.
    function TryPickBankMiddle(const ABank: string; out AX: Double): Boolean;
      overload;
    // The same, from the half of the screen ASide names when the shelves
    // to pick from have any there: below 0 the left, above 0 the right,
    // 0 either
    function TryPickBankMiddle(const ABank: string; ASide: Integer;
      out AX: Double): Boolean; overload;
    // The parked carousel tagged ATag comes down to its track and turns
    // once all its pads are on it. False when no carousel carries the tag;
    // True and nothing more for one not parked or flown in already.
    function TryFlyInCarousel(const ATag: string): Boolean;
    // A carousel flown in does not turn yet: a pad of it is still coming
    // down or waits on its slot for the rest
    function CarouselLanding: Boolean;
    // The pads that stray in the flock AFlock are let go. False when no pad
    // strays in it.
    function TryLaunchFlock(const AFlock: string): Boolean;
    // The pads that stray in the flock AFlock fly out quietly and stay out.
    // False when no pad strays in it.
    function TryDismissFlock(const AFlock: string): Boolean;
    // The carousel tagged ATag runs down to a standstill over AHaltSeconds,
    // then its pads break one every AStepSeconds. False when no carousel
    // that may break carries the tag.
    function TryBreakCarousel(const ATag: string; AHaltSeconds,
      AStepSeconds: Single): Boolean;
    // A rebuild or a restore is asked for or flying
    function Rebuilding: Boolean;
    // Every pad of the group tagged AGroup stands where the level file
    // puts it
    function GroupRestored(const AGroup: string): Boolean;
    // A pad of the group tagged AGroup is knocked off its place
    function GroupKnocked(const AGroup: string): Boolean;
    // One tick only, for the game to voice: a pad in front turned the
    // corner of its flight; a pad landed flush beside one on its cell
    property CornerTurned: Boolean read FCornerTurned;
    property PairDocked: Boolean read FPairDocked;
    // One tick only, for the game to voice: a shelf of the hero's screen
    // came out all the way and latched
    property ShelfLatched: Boolean read FShelfLatched;
    // The deck the feet stand on: at AFeetY, spanning some of
    // ALeft..ARight. nil when there is none.
    function DeckUnder(AScreen: Integer; ALeft, ARight,
      AFeetY: Double): TPad;
    // The deck the feet stood on a tick ago, which carries them this tick
    function DeckCarrying(AScreen: Integer; ALeft, ARight,
      AFeetY: Double): TPad;
    // For what is a point and no body - a shard, the eye of the disc: the
    // way of this tick of the deck it lay on a tick ago, and how far under
    // its place the deck it lies on is drawn there. 0 with no deck
    function CarryAt(AScreen: Integer; AX, AFeetY: Double): TSdlFPoint;
    function SwayAt(AScreen: Integer; AX, AFeetY: Double;
      AAlpha: Single): Double;
    // A deck the feet stood on a tick ago has gone from under them this
    // tick, and not by moving: a shelf has started into its wall
    function DeckWithdrawn(AScreen: Integer; ALeft, ARight,
      AFeetY: Double): Boolean;
    // The deck the feet came down onto between two ticks: the feet were
    // not below it at APrevY and are not above it at AFeetY - for the
    // hero, a deck rising into still feet catches them too. The highest one when the
    // feet passed several. AIgnored, which may be nil, is the deck the
    // feet are dropping through: every deck at its height is let by, or a
    // drop on the seam of two pads side by side would land on the
    // neighbour.
    function DeckCrossed(AScreen: Integer; ALeft, ARight, APrevY,
      AFeetY: Double; const AIgnored: TPad): TPad;
    // A body at the point: what stops the boss, the sparks and the debris
    function BodyAt(AScreen: Integer; AX, AY: Single): Boolean;
    // A body at the point that bursts bullets
    function StopsBulletAt(AScreen: Integer; AX, AY: Single): Boolean;
    // The bodies of the screen's pads standing in front: the matter of
    // the pads. A pad in the depth is none.
    function Bodies(AScreen: Integer): TArray<TSdlFRect>;
    // The pad the rigs tagged ATag hang on: by its own tag, or by the tag
    // of its failing look - AFailingLook says which. nil when none.
    function FindWearer(const ATag: string; out AFailingLook: Boolean): TPad;
    // The pad tagged ATag; nil when none
    function FindTagged(const ATag: string): TPad;
    // The pads that drift, asleep or sent, in the order of the level file
    function Drifters: TArray<TPad>;
    // A pad of the pool of AScreen, AWidth units wide, asleep in it; nil
    // when every such pad is sent
    function FreeDrifter(AScreen, AWidth: Integer): TPad;
    // Every pad that drifts back to sleep in its pool
    procedure LetGoDrifters;
    // The pads of AScreen that are there: not dormant, in the order of the
    // level file
    function Standing(AScreen: Integer): TArray<TPad>;
    // The boss's body struck: the pad it struck, if one, is knocked the
    // way the body went - a cell, or as far as the walls, AFence and the
    // other pads let it; on a screen whose group is being rebuilt it only
    // rocks
    procedure Shove(AScreen: Integer; const ABlow: TPadBlow;
      const AFence: TPadFence);
    // The pads of one layer. The game draws the deep ones first, then
    // what hangs on them, then the ones in front, which pass before both.
    procedure Draw(AScreen: Integer; AAlpha: Single; ALayer: TPadLayer);
  end;

implementation

uses
  System.Math, Game.Space;

const
  // Seconds and units a second in JSON, ticks and units a tick in the
  // code; the logic runs 33 ticks a second (tickRate of Game.Config)
  LogicTicksPerSecond = 33;
  // The feet stand on a deck this close to it: a fraction left by
  // arithmetic must not drop a rider
  DeckSlop = 0.5;
  // One sway of the bob. Neighbours sway out of step by where they stand
  // across the screen: a row of pads ripples.
  BobPeriodTicks = 3 * LogicTicksPerSecond;
  // The sag: a landing kicks the deck down by its speed times the gain,
  // no harder than the cap; a spring brings it back with a damped bounce
  SagGain = 0.6;
  SagMaxKick = 2.7; // about three units down at the deepest
  SagStiffness = 0.18;
  SagDamping = 0.3;
  SagRest = 0.05; // closer than this, at rest
  // The knock: a cell a blow; out in KnockOutTicks, home again over
  // KnockBackTicks that end with the blow's ticks - the boss's stun: when
  // he flies again, the arena is as he left it
  NoKnock = -1;
  KnockReach = TileSize;
  KnockOutTicks = 6;
  KnockBackTicks = 12;
  // A rider slides down a heeled deck this many units a tick for the
  // sine of the heel: at about 30 degrees as fast as he walks
  HeelSlideGain = 4.0;
  // The pad rocks after the blow: the tilt in degrees at its widest, how
  // fast it dies away and one rock in ticks
  KnockTilt = 7.0;
  KnockTiltDecayTicks = 12.0;
  KnockTiltPeriodTicks = 8.0;
  // A knocked body is tried against the walls a hair inside its edges:
  // flush against a wall is not in it
  WallProbeInset = 0.01;
  // Feet on the very edge of a deck stand on it: a fraction left by
  // arithmetic - a rider carried a unit at a time - must not drop them
  EdgeSlop = 0.001;
  NoFlight = -1;
  NoCommand = -1;
  NoBreak = -1;
  // A flying pad stills its bob over this many ticks and takes it up
  // again over as many on its cell
  BobFadeTicks = 10;
  // A pad's jets flare this many ticks before it leaves its place
  ThrustLeadTicks = 10;
  // The fastest bullet flies 12 units a tick and strikes with a point: a
  // body shallower than this would be flown through between two ticks
  ThinnestBody = TileSize div 2;
  // A pad flown into the depth all the way, as it looks there
  FlownDeep: TPadDeepLook = (Scale: DeepScale; Tone: DeepTone; Sink: 0);
  // A plunged pad comes to rest this far under the screen: past the line
  // where the game takes a faller out of the pit, 66 units under it, so a
  // hero riding the pad down is in the pit before it stops
  PlungeDepth = 3 * TileSize;
  // A rebuild throws this many formations at most - screen 17 needs some
  // two hundred at the most, a score on average -, then falls back on the
  // level file's own, if that lies in the zone
  MaxThrows = 500;

// Eased in and out: the pad sets off and comes to a stop gently
function Smoothstep(AShare: Double): Double;
begin
  Result := AShare * AShare * (3 - 2 * AShare);
end;

// ---------------------------------------------------------------------------
// TPad
// ---------------------------------------------------------------------------

constructor TPad.Create(const APlacement: TPadPlacement;
  ATexture: PSdlTexture; const AOrbit: TCarouselOrbit;
  const AFailLook: TPadFailLook);
var
  ArtWidth, ArtHeight: Integer;
begin
  inherited Create;
  FPlacement := APlacement;
  FTexture := ATexture;
  // No picture: a deck of the collision grid, a cell deep as the wall was
  FPictureHeight := TileSize;
  if ATexture <> nil then
  begin
    SDL_QueryTexture(ATexture, nil, nil, @ArtWidth, @ArtHeight);
    FPictureHeight := Round(APlacement.Width * ArtHeight / ArtWidth);
  end;
  FBodyDepth := EnsureRange(FPictureHeight, ThinnestBody, TileSize);
  FOrbit := AOrbit;
  FFailLook := AFailLook;
  FDeep := FlownDeep;
  if APlacement.Shelf.Slides then
    FDeep := APlacement.Shelf.Deep;
  BuildCycle;
  Rewind;
end;

// The place of the level file is the first stop. There and back passes
// every stop twice but the two ends; round goes back to the first.
procedure TPad.BuildCycle;
var
  Start: TPadStop;
begin
  if FPlacement.Path.Route = prNone then
    Exit;

  Start.X := FPlacement.X;
  Start.Y := FPlacement.Y;
  FStops := [Start] + FPlacement.Path.Stops;
  if FPlacement.Path.Route = prPingPong then
    for var i := High(FPlacement.Path.Stops) - 1 downto 0 do
      FStops := FStops + [FPlacement.Path.Stops[i]];

  FPauseTicks := Round(FPlacement.Path.Pause * LogicTicksPerSecond);
  SetLength(FLegTicks, Length(FStops));
  FCycleTicks := 0;
  for var i := 0 to High(FStops) do
  begin
    var Next := FStops[(i + 1) mod Length(FStops)];
    var Distance := Hypot(Next.X - FStops[i].X, Next.Y - FStops[i].Y);
    FLegTicks[i] := Max(1,
      Round(Distance / FPlacement.Path.Speed * LogicTicksPerSecond));
    Inc(FCycleTicks, FLegTicks[i] + FPauseTicks);
  end;
end;

// The dice of a plunging pad go by where it stands: two of them twitch
// out of step
function PlungeSeed(const APlacement: TPadPlacement): Cardinal;
begin
  Result := (Cardinal(APlacement.X) shl 16) xor
    (Cardinal(APlacement.Screen) shl 8) xor Cardinal(APlacement.Y);
end;

procedure TPad.Rewind;
begin
  FDormant := FPlacement.Dormant or FPlacement.Drift or FPlacement.Stowed;
  FShelf.Build(FPlacement.Shelf);
  FShelfCommandAt := NoCommand;
  FShelfTold := False;
  FFailed := False;
  FBreakAt := NoBreak;
  FClock := 0;
  FPathLeft := FPlacement.X;
  FPathTop := FPlacement.Y;
  // The placement holds the start rounded to whole units; the riders
  // seated on the pad stand on the start itself
  if FOrbit.Rides then
    RewindOrbit;
  FKnockFromX := 0;
  FKnockFromY := 0;
  FKnockToX := 0;
  FKnockToY := 0;
  FKnockClock := NoKnock;
  FKnockTicks := 0;
  FSwing.Rewind;
  FLeft := FPathLeft;
  FTop := FPathTop;
  FPrevLeft := FLeft;
  FPrevTop := FTop;
  FSag := 0;
  FSagSpeed := 0;
  FFlightClock := NoFlight;
  FComeTicks := 0;
  FComeClock := 0;
  FTurnedCorner := False;
  FLanded := False;
  FLatched := False;
  FBobX := FPlacement.X;
  FBobShare := 1;
  FPlunge.Rewind(FPlacement.Plunge,
    ScreenHeight + PlungeDepth - FPlacement.Y, PlungeSeed(FPlacement));
  FStray.Rewind(FPlacement.Stray, FPlacement.Width, FPlacement.X,
    FPlacement.Y);
  FHeel := 0;
  FLastHeel := 0;
  FWasBehind := Behind;
end;

// A leg, then the pause at the stop it ends at, round the cycle
procedure TPad.PlaceOnPath;
begin
  if FPlacement.Stray.Strays then
  begin
    FPathLeft := FStray.Left;
    FPathTop := FStray.Top;
    Exit;
  end;
  if FOrbit.Rides then
  begin
    PlaceOnOrbit;
    Exit;
  end;
  if Length(FStops) < 2 then
    Exit;

  var Time := FClock mod FCycleTicks;
  for var i := 0 to High(FStops) do
  begin
    var From := FStops[i];
    var Next := FStops[(i + 1) mod Length(FStops)];
    if Time < FLegTicks[i] then
    begin
      var Share := Smoothstep(Time / FLegTicks[i]);
      FPathLeft := From.X + (Next.X - From.X) * Share;
      FPathTop := From.Y + (Next.Y - From.Y) * Share;
      Exit;
    end;
    Dec(Time, FLegTicks[i]);
    if Time < FPauseTicks then
    begin
      FPathLeft := Next.X;
      FPathTop := Next.Y;
      Exit;
    end;
    Dec(Time, FPauseTicks);
  end;
end;

// The track is the path of the middle of the deck; off it the pad keeps
// over its slot, where the track starts it
procedure TPad.PlaceOnOrbit;
var
  MiddleX, DeckY: Double;
begin
  var Time: Double := 0;
  case FOrbitPhase of
    opTurning:
      Time := FOrbit.Clock(FOrbitClock);
    opHalting:
      Time := FOrbit.Halting(FHaltFrom, FHaltTicks, FHaltClock);
  end;
  FOrbit.Place(Time, MiddleX, DeckY);
  case FOrbitPhase of
    opParked:
      DeckY := PadParkedTop;
    opLanding:
      DeckY := FLanding.DeckAt(FLandingClock);
  end;
  FPathLeft := MiddleX - FPlacement.Width / 2;
  FPathTop := DeckY;
end;

procedure TPad.RewindOrbit;
begin
  FOrbitClock := 0;
  FLandingClock := 0;
  FOrbitPhase := opTurning;
  if FOrbit.Parked then
    FOrbitPhase := opParked;
  PlaceOnOrbit;
end;

procedure TPad.TickOrbit;
begin
  if not FOrbit.Rides then
    Exit;
  case FOrbitPhase of
    opTurning:
      Inc(FOrbitClock);
    opLanding:
      begin
        Inc(FLandingClock);
        if FLandingClock >= FLanding.Done then
          FOrbitPhase := opOnSlot;
      end;
    opHalting:
      Inc(FHaltClock);
  end;
end;

procedure TPad.Land;
begin
  if FOrbitPhase <> opParked then
    Exit;
  FLanding := FOrbit.Landing(PadParkedTop);
  FLandingClock := 0;
  FOrbitPhase := opLanding;
end;

procedure TPad.StartTurning;
begin
  if FOrbitPhase <> opOnSlot then
    Exit;
  FOrbitClock := 0;
  FOrbitPhase := opTurning;
end;

// A pad still on its slot stands where it is: its clock has not started
procedure TPad.BreakDown(AHaltTicks, AFailTicks: Integer);
begin
  if not FOrbit.Rides or (FOrbitPhase in [opParked, opLanding, opHalting]) then
    Exit;
  FHaltFrom := 0;
  FHaltTicks := 0;
  if FOrbitPhase = opTurning then
  begin
    FHaltFrom := FOrbitClock;
    FHaltTicks := AHaltTicks;
  end;
  FHaltClock := 0;
  FOrbitPhase := opHalting;
  FBreakAt := FClock + 1 + AFailTicks;
end;

procedure TPad.Launch(ASeed: Cardinal);
begin
  if FPlacement.Stray.Strays then
    FStray.Launch(ASeed);
end;

procedure TPad.Dismiss;
begin
  if FPlacement.Stray.Strays then
    FStray.Dismiss;
end;

// It falls from where it stands now, as far under the screen as a pad of
// the level file falls from its place; the dice go by its place, as ever
procedure TPad.Fail;
begin
  FBreakAt := NoBreak;
  if not FFailLook.Breaks then
    Exit;
  FFailed := True;
  FPlunge.Rewind(FFailLook.Plunge, ScreenHeight + PlungeDepth - FPathTop,
    PlungeSeed(FPlacement));
end;

// The bob's ripple goes with the pad: on its cell the pad sways in step
// with the ripple where it has landed
procedure TPad.TickFlight;
begin
  if not Flying then
    Exit;
  Inc(FFlightClock);
  FFlight.Place(FFlightClock, FPathLeft, FPathTop);
  FBobX := FPathLeft;
  // In the depth a corner is turned out of earshot
  FTurnedCorner := not FFlight.Deep and FFlight.TurnsCorner(FFlightClock);
  FLanded := FFlightClock = FFlight.Done;
  // A tick past the end: the last tick of coming out of the depth is
  // still drawn between the ticks
  if FFlightClock > FFlight.Done then
    FFlightClock := NoFlight;
end;

procedure TPad.TickBob;
begin
  if Flying then
    FBobShare := Max(0.0, FBobShare - 1 / BobFadeTicks)
  else
    FBobShare := Min(1.0, FBobShare + 1 / BobFadeTicks);
end;

procedure TPad.TickSag;
begin
  FSagSpeed := FSagSpeed - SagStiffness * FSag - SagDamping * FSagSpeed;
  FSag := FSag + FSagSpeed;
  if (Abs(FSag) < SagRest) and (Abs(FSagSpeed) < SagRest) then
  begin
    FSag := 0;
    FSagSpeed := 0;
  end;
end;

// How far off its path the pad is: eased out, held, eased home
procedure TPad.KnockOffset(out AX, AY: Double);
begin
  AX := 0;
  AY := 0;
  if FKnockClock = NoKnock then
    Exit;
  if FKnockClock < KnockOutTicks then
  begin
    var OutShare := Smoothstep(FKnockClock / KnockOutTicks);
    AX := FKnockFromX + (FKnockToX - FKnockFromX) * OutShare;
    AY := FKnockFromY + (FKnockToY - FKnockFromY) * OutShare;
    Exit;
  end;
  var BackFrom := FKnockTicks - KnockBackTicks;
  var HeldShare: Double := 1;
  if FKnockClock >= BackFrom then
    HeldShare := 1 - Smoothstep((FKnockClock - BackFrom) / KnockBackTicks);
  AX := FKnockToX * HeldShare;
  AY := FKnockToY * HeldShare;
end;

procedure TPad.TickKnock;
begin
  if FKnockClock = NoKnock then
    Exit;
  Inc(FKnockClock);
  if FKnockClock >= FKnockTicks then
    FKnockClock := NoKnock;
end;

procedure TPad.Tick(AOnView, AHeroAboard: Boolean; ABeltWay: Double);
begin
  FPrevLeft := FLeft;
  FPrevTop := FTop;
  FWasBehind := Behind;
  FTurnedCorner := False;
  FLanded := False;
  FLatched := False;
  if not AOnView then
    Exit;
  Inc(FClock);
  // A shelf told to sleep in mercy waits under the hero's feet, a tick at
  // a time, and goes as soon as he is off
  var Spares := AHeroAboard and FShelfCommand.SpareHero and
    (FShelfCommand.Call = scSleep);
  if (FClock = FShelfCommandAt) and Spares then
    FShelfCommandAt := FClock + 1
  else if FClock = FShelfCommandAt then
  begin
    FShelf.Command(FClock, FShelfCommand);
    FShelfCommandAt := NoCommand;
  end;
  FLatched := FShelf.Latches(FClock);
  TickOrbit;
  if FPlacement.Stray.Strays then
    FStray.Tick(AHeroAboard);
  PlaceOnPath;
  if FPlacement.Drift and not FDormant then
    FPathLeft := FPathLeft + ABeltWay;
  if FClock = FBreakAt then
    Fail;
  TickFlight;
  TickBob;
  TickSag;
  TickKnock;
  FSwing.Tick;
  if Coming then
    Inc(FComeClock);
  FPlunge.Tick;
  var OffX, OffY, SwungX, SwungY: Double;
  KnockOffset(OffX, OffY);
  FSwing.Offset(SwungX, SwungY);
  FLeft := FPathLeft + OffX + SwungX + FComeFrom.X * ComeShare;
  FTop := FPathTop + OffY + SwungY + FPlunge.Below + FComeFrom.Y * ComeShare;
end;

procedure TPad.TellShelf(const ACommand: TShelfCommand; ADelayTicks: Integer);
begin
  FShelfCommand := ACommand;
  FShelfCommandAt := FClock + 1 + ADelayTicks;
  FShelfTold := True;
end;

procedure TPad.Park(ATop: Double);
begin
  FPathTop := ATop;
  FTop := ATop;
  FPrevTop := ATop;
  FWasBehind := Behind;
end;

procedure TPad.Knock(ADX, ADY: Double; ATicks: Integer);
begin
  // Where a swing has it is no part of the knock
  var SwungX, SwungY: Double;
  FSwing.Offset(SwungX, SwungY);
  FKnockFromX := FLeft - FPathLeft - SwungX;
  FKnockFromY := FTop - FPathTop - SwungY;
  FKnockToX := FKnockFromX + ADX;
  FKnockToY := FKnockFromY + ADY;
  FKnockClock := 0;
  // Out and home, if nothing else
  FKnockTicks := Max(ATicks, KnockOutTicks + KnockBackTicks);
end;

function TPad.Travels: Boolean;
begin
  Result := (Length(FStops) >= 2) or FOrbit.Rides or
    FPlacement.Stray.Strays or FPlacement.Drift;
end;

function TPad.Knocked: Boolean;
begin
  Result := (FKnockClock <> NoKnock) or FSwing.Swings;
end;

// From its place, not from where a swing under way has it
procedure TPad.SwingFrom(const AHeart: TSdlFPoint);
var
  Place: TSdlFPoint;
begin
  Place.X := FPathLeft + FPlacement.Width / 2;
  Place.Y := FPathTop + TileSize / 2;
  FSwing.Start(AHeart, Place);
end;

procedure TPad.Fly(const AFlight: TPadFlight);
begin
  FFlight := AFlight;
  FFlightClock := 0;
end;

procedure TPad.Wake;
begin
  FDormant := False;
  FHeel := 0;
  FLastHeel := 0;
end;

procedure TPad.Doze;
begin
  FDormant := True;
end;

procedure TPad.SetAdrift(AX, AY: Double);
begin
  if not FPlacement.Drift then
    Exit;
  FDormant := False;
  FComeTicks := 0;
  FComeClock := 0;
  FlyTo(AX, AY, 0);
end;

procedure TPad.Carry(AWay: Double);
begin
  FPathLeft := FPathLeft + AWay;
end;

procedure TPad.Carry(AWayX, AWayY: Double);
begin
  FPathLeft := FPathLeft + AWayX;
  FPathTop := FPathTop + AWayY;
end;

procedure TPad.Heel(ADegrees: Double);
begin
  FLastHeel := FHeel;
  FHeel := ADegrees;
end;

function TPad.HeelAt(AAlpha: Single): Double;
begin
  Result := FLastHeel + (FHeel - FLastHeel) * AAlpha + FSwing.LeanAt(AAlpha);
end;

// The picture turns about its middle, half its height under the deck
function TPad.HeelLift(AX: Double; AAlpha: Single): Double;
begin
  var Angle := DegToRad(HeelAt(AAlpha));
  var Across := AX - (FLeft + FPlacement.Width / 2);
  Result := Across * Sin(Angle) + FPictureHeight / 2 * (1 - Cos(Angle));
end;

function TPad.Sway(AX: Double; AAlpha: Single): Double;
begin
  // The lift is told from the whole unit the riders stand on, the way
  // between two ticks with it
  var Fraction: Double := FTop - Round(FTop);
  var Sunk: Double := Lift(AAlpha) - Fraction - Glide(AAlpha).Y;
  var Angle: Double := DegToRad(PictureAngle(AAlpha));
  var Across: Double := AX - (FLeft + FPlacement.Width / 2);
  Result := Sunk + Across * Sin(Angle) + FPictureHeight / 2 * (1 - Cos(Angle));
end;

// Degrees clockwise
function TPad.PictureAngle(AAlpha: Single): Double;
begin
  Result := Tilt(AAlpha) + FPlunge.Lean + FStray.Lean + HeelAt(AAlpha);
end;

function TPad.RiderSlide: Double;
begin
  Result := HeelSlideGain * Sin(DegToRad(FHeel));
end;

procedure TPad.SetAdriftComing(AX, AY: Double; const AFrom: TSdlFPoint;
  ATicks: Integer);
begin
  if not FPlacement.Drift then
    Exit;
  SetAdrift(AX, AY);
  FComeFrom := AFrom;
  FComeTicks := ATicks;
  FLeft := AX + FComeFrom.X * ComeShare;
  FTop := AY + FComeFrom.Y * ComeShare;
  FPrevLeft := FLeft;
  FPrevTop := FTop;
end;

function TPad.Coming: Boolean;
begin
  Result := FComeClock < FComeTicks;
end;

// How much of the way in is left: easing out as a square, the last of it
// at the road's own pace
function TPad.ComeShare: Double;
begin
  if not Coming then
    Exit(0);
  Result := Sqr(1 - FComeClock / FComeTicks);
end;

// From where the path or the last flight left it; a knock is not minded,
// a scene flies a pad nothing rams
procedure TPad.FlyTo(AX, AY: Double; ATicks: Integer);
begin
  var Distance := Hypot(AX - FPathLeft, AY - FPathTop);
  if (ATicks > 0) and (Distance > 0) then
  begin
    Fly(StraightFlight(FPathLeft, FPathTop, AX, AY, ATicks, CalmPace));
    Exit;
  end;
  FFlightClock := NoFlight;
  FPathLeft := AX;
  FPathTop := AY;
  FLeft := AX;
  FTop := AY;
  FPrevLeft := AX;
  FPrevTop := AY;
  FBobX := AX;
end;

procedure TPad.FlyEased(AX, AY: Double; ATicks: Integer; AEase: TMotionEase);
begin
  var Distance := Hypot(AX - FPathLeft, AY - FPathTop);
  if (ATicks > 0) and (Distance > 0) then
  begin
    Fly(EasedFlight(FPathLeft, FPathTop, AX, AY, ATicks, AEase));
    Exit;
  end;
  FlyTo(AX, AY, 0);
end;

function TPad.Flying: Boolean;
begin
  Result := FFlightClock <> NoFlight;
end;

function TPad.Thrusting: Boolean;
begin
  Result := Flying and (FFlightClock >= FFlight.Depart - ThrustLeadTicks) and
    (FFlightClock <= FFlight.Arrive);
end;

function TPad.Effort: Single;
begin
  var Landing := FOrbitPhase = opLanding;
  if Thrusting or Landing or Coming or FShelf.Warns(FClock) then
    Exit(1);
  if FPlacement.Stray.Strays then
    Exit(FStray.Effort);
  Result := FPlunge.Effort;
end;

function TPad.Settled: Boolean;
begin
  Result := not Flying or (FFlightClock >= FFlight.Done);
end;

function TPad.FlushWith(const AOther: TPad): Boolean;
begin
  var OnOneLine := Abs(FPathTop - AOther.FPathTop) < DeckSlop;
  var MeetsOnLeft :=
    Abs(AOther.FPathLeft + AOther.FPlacement.Width - FPathLeft) < DeckSlop;
  var MeetsOnRight :=
    Abs(FPathLeft + FPlacement.Width - AOther.FPathLeft) < DeckSlop;
  var Meets := MeetsOnLeft or MeetsOnRight;
  Result := OnOneLine and Meets;
end;

function TPad.MeantOut: Boolean;
begin
  if FShelfTold then
    Exit(FShelfCommand.Call = scWake);
  var Shelf := FPlacement.Shelf;
  Result := not Shelf.Held or (Shelf.HeldStand = shOut);
end;

function TPad.Behind: Boolean;
begin
  var FlownBehind := Flying and FFlight.Behind(FFlightClock);
  var OutOfRoom := FPlacement.Stray.Strays and not FStray.Deck;
  Result := FlownBehind or not FShelf.Holds(FClock) or OutOfRoom or
    FDormant;
end;

function TPad.RigDepth(AAlpha: Single): Double;
begin
  Result := 0;
  if Flying then
    Result := Smoothstep(FFlight.Depth(FFlightClock - 1 + AAlpha));
end;

function TPad.Depth(AAlpha: Single): Double;
begin
  var SlidIn := Smoothstep(FShelf.Depth(FClock - 1 + AAlpha));
  Result := Max(RigDepth(AAlpha), SlidIn);
end;

// A damped rock from the blow on, drawn only
function TPad.Tilt(AAlpha: Single): Double;
begin
  if FKnockClock = NoKnock then
    Exit(0);
  var Time := FKnockClock - 1 + AAlpha;
  if Time < 0 then
    Exit(0);
  Result := KnockTilt * Exp(-Time / KnockTiltDecayTicks) *
    Sin(2 * Pi * Time / KnockTiltPeriodTicks);
end;

function TPad.ClearOf(const AOther: TPad; ADX, ADY: Double): Boolean;
begin
  var MovedLeft := FLeft + ADX;
  var MovedTop := FTop + ADY;
  Result := (MovedLeft + FPlacement.Width <= AOther.Left) or
    (AOther.Right <= MovedLeft) or (MovedTop + TileSize <= AOther.Top) or
    (AOther.Top + TileSize <= MovedTop);
end;

procedure TPad.Press(ASpeed: Double);
begin
  if FShelf.Slides or (FPlacement.Sprite = '') then
    Exit;
  FSagSpeed := FSagSpeed + Min(ASpeed * SagGain, SagMaxKick);
end;

procedure TPad.Tread;
begin
  FPlunge.Tread;
end;

function TPad.Lift(AAlpha: Single): Double;
begin
  var Fraction := FTop - Round(FTop);
  Result := Fraction + Glide(AAlpha).Y + FSag + FPlunge.Dip + FStray.Dip;
  if FPlacement.Bob <= 0 then
    Exit;
  var Time := FClock - 1 + AAlpha;
  var Phase := Time / BobPeriodTicks + FBobX / ScreenWidth;
  var Sway := FPlacement.Bob * Smoothstep(FBobShare);
  Result := Result + Sway * Sin(2 * Pi * Phase);
end;

function TPad.Glide(AAlpha: Single): TSdlFPoint;
begin
  var Back := 1 - AAlpha;
  Result.X := Back * (FPrevLeft - FLeft);
  Result.Y := Back * (FPrevTop - FTop);
end;

function TPad.GetRight: Double;
begin
  Result := FLeft + FPlacement.Width;
end;

function TPad.MotionX: Double;
begin
  Result := FLeft - FPrevLeft;
end;

function TPad.DeckSpans(ALeft, ARight: Double): Boolean;
begin
  Result := (ALeft <= Right + EdgeSlop) and (ARight >= FLeft - EdgeSlop);
end;

function TPad.DeckSpannedBefore(ALeft, ARight: Double): Boolean;
begin
  Result := (ALeft <= FPrevLeft + FPlacement.Width + EdgeSlop) and
    (ARight >= FPrevLeft - EdgeSlop);
end;

function TPad.BodyHolds(AX, AY: Single): Boolean;
begin
  Result := (AX >= FLeft) and (AX < Right) and (AY >= FTop) and
    (AY < FTop + FBodyDepth);
end;

function TPad.Body: TSdlFRect;
begin
  Result.X := FLeft;
  Result.Y := FTop;
  Result.W := FPlacement.Width;
  Result.H := FBodyDepth;
end;

function TPad.Middle: TSdlFPoint;
begin
  Result.X := FPlacement.Width / 2;
  Result.Y := FPictureHeight / 2;
end;

// In the depth smaller about its middle, darker, and as far down as it
// sinks there
procedure TPad.Draw(const ASprites: TSpriteRenderer; AAlpha: Single);
var
  Dest: TSdlFRect;
begin
  if (FTexture = nil) or FDormant then
    Exit;

  var Sunk := Depth(AAlpha);
  var Scale := 1 - (1 - FDeep.Scale) * Sunk;
  var Tone := 1 - (1 - FDeep.Tone) * Sunk;
  var Pivot := Middle;
  Dest.W := FPlacement.Width * Scale;
  Dest.H := FPictureHeight * Scale;
  Dest.X := FLeft + Glide(AAlpha).X + Pivot.X * (1 - Scale);
  // As the riders are drawn, so the feet do not flicker into the deck
  Dest.Y := Round(FTop) + Lift(AAlpha) + Pivot.Y * (1 - Scale) +
    FDeep.Sink * Sunk;
  var Texture := FTexture;
  if FFailed then
    Texture := FFailLook.Texture;
  TintTexture(Texture, Round(FPlacement.Tint.R * Tone),
    Round(FPlacement.Tint.G * Tone), Round(FPlacement.Tint.B * Tone));
  ASprites.DrawRectF(Texture, Dest, PictureAngle(AAlpha));
end;

// ---------------------------------------------------------------------------
// TPadWorld
// ---------------------------------------------------------------------------

// What the pad becomes when its carousel breaks; nothing for a pad of no
// carousel that may break
function FailLookOf(const ACache: TSpriteCache; const ALevel: TLevel;
  const APlacement: TPadPlacement): TPadFailLook;
var
  Carousel: TCarousel;
begin
  Result := Default(TPadFailLook);
  var Breaks := TryFindCarousel(ALevel.Carousels, APlacement.Carousel,
    Carousel) and Carousel.Failing.Breaks;
  if not Breaks then
    Exit;
  Result.Breaks := True;
  Result.Texture := ACache.Get(Carousel.Failing.Sprite);
  Result.Plunge := Carousel.Failing.Plunge;
end;

// A deck of the collision grid has no sprite and asks the cache for none
function PadTexture(const ACache: TSpriteCache;
  const APlacement: TPadPlacement): PSdlTexture;
begin
  Result := nil;
  if APlacement.Sprite <> '' then
    Result := ACache.Get(APlacement.Sprite);
end;

constructor TPadWorld.Create(const ASprites: TSpriteRenderer;
  const ACache: TSpriteCache; const ALevel: TLevel;
  const AReach: TJumpReach; ASeed: Cardinal);
begin
  inherited Create;
  FSprites := ASprites;
  FLevel := ALevel;
  FReach := AReach;
  FPads := TObjectList<TPad>.Create(True);
  var Placements := ALevel.Pads;
  for var i := 0 to High(Placements) do
    FPads.Add(TPad.Create(Placements[i], PadTexture(ACache, Placements[i]),
      OrbitOf(ALevel.Carousels, Placements, i),
      FailLookOf(ACache, ALevel, Placements[i])));
  Rewind(ASeed);
end;

destructor TPadWorld.Destroy;
begin
  FPads.Free;
  inherited;
end;

procedure TPadWorld.Tick(AScreen: Integer; const AHeroDeck: TPad;
  ABeltWay: Double);
begin
  StartAskedRebuild(AScreen);
  for var Pad in FPads do
    Pad.Tick(Pad.Screen = AScreen, Pad = AHeroDeck, ABeltWay);
  LetGoPastLeft;
  TurnLandedCarousels;
  HearFlights;
  HearShelves;
  if not GroupFlying(FFlyingGroup) then
    FFlyingGroup := '';
end;

procedure TPadWorld.HearFlights;
begin
  FCornerTurned := False;
  FPairDocked := False;
  for var Pad in FPads do
  begin
    var Docked := Pad.Landed and DocksBeside(Pad);
    FCornerTurned := FCornerTurned or Pad.TurnedCorner;
    FPairDocked := FPairDocked or Docked;
  end;
end;

procedure TPadWorld.HearShelves;
begin
  FShelfLatched := False;
  for var Pad in FPads do
    FShelfLatched := FShelfLatched or Pad.Latched;
end;

// A pad of the screen, in no flight or done with it, stands flush beside
// APad
function TPadWorld.DocksBeside(const APad: TPad): Boolean;
begin
  for var Other in FPads do
    if (Other <> APad) and (Other.Screen = APad.Screen) and Other.Settled and
      APad.FlushWith(Other) then
      Exit(True);
  Result := False;
end;

procedure TPadWorld.Rewind(ASeed: Cardinal);
begin
  for var Pad in FPads do
    Pad.Rewind;
  ParkGroups;
  FAsked := Default(TRebuildAsk);
  FFlyingGroup := '';
  FCornerTurned := False;
  FPairDocked := False;
  FShelfLatched := False;
  // An xorshift seeded with zero stays at zero
  FDice.Seed := ASeed or 1;
end;

function TPadWorld.DeckUnder(AScreen: Integer; ALeft, ARight,
  AFeetY: Double): TPad;
begin
  for var Pad in FPads do
    if (Pad.Screen = AScreen) and not Pad.Behind and
      (Abs(Pad.Top - AFeetY) < DeckSlop) and Pad.DeckSpans(ALeft, ARight) then
      Exit(Pad);
  Result := nil;
end;

function TPadWorld.DeckCarrying(AScreen: Integer; ALeft, ARight,
  AFeetY: Double): TPad;
begin
  for var Pad in FPads do
    if (Pad.Screen = AScreen) and not Pad.Behind and
      (Abs(Pad.PrevTop - AFeetY) < DeckSlop) and
      Pad.DeckSpannedBefore(ALeft, ARight) then
      Exit(Pad);
  Result := nil;
end;

function TPadWorld.CarryAt(AScreen: Integer; AX, AFeetY: Double): TSdlFPoint;
begin
  Result := Default(TSdlFPoint);
  var Deck := DeckCarrying(AScreen, AX, AX, AFeetY);
  if Deck = nil then
    Exit;
  Result.X := Deck.MotionX;
  Result.Y := Deck.Top - Deck.PrevTop;
end;

function TPadWorld.SwayAt(AScreen: Integer; AX, AFeetY: Double;
  AAlpha: Single): Double;
begin
  var Deck := DeckUnder(AScreen, AX, AX, AFeetY);
  if Deck = nil then
    Exit(0);
  Result := Deck.Sway(AX, AAlpha);
end;

function TPadWorld.DeckWithdrawn(AScreen: Integer; ALeft, ARight,
  AFeetY: Double): Boolean;
begin
  for var Pad in FPads do
    if (Pad.Screen = AScreen) and Pad.Behind and not Pad.WasBehind and
      (Abs(Pad.PrevTop - AFeetY) < DeckSlop) and
      Pad.DeckSpannedBefore(ALeft, ARight) then
      Exit(True);
  Result := False;
end;

function TPadWorld.DeckCrossed(AScreen: Integer; ALeft, ARight, APrevY,
  AFeetY: Double; const AIgnored: TPad): TPad;
begin
  Result := nil;
  for var Pad in FPads do
  begin
    var DroppedThrough := (AIgnored <> nil) and
      (Abs(Pad.Top - AIgnored.Top) < DeckSlop);
    if DroppedThrough or (Pad.Screen <> AScreen) or Pad.Behind then
      Continue;
    var Crossed := (APrevY <= Pad.PrevTop) and (AFeetY >= Pad.Top);
    if not Crossed or not Pad.DeckSpans(ALeft, ARight) then
      Continue;
    if (Result = nil) or (Pad.Top < Result.Top) then
      Result := Pad;
  end;
end;

function TPadWorld.BodyAt(AScreen: Integer; AX, AY: Single): Boolean;
begin
  for var Pad in FPads do
    if (Pad.Screen = AScreen) and not Pad.Behind and Pad.BodyHolds(AX, AY) then
      Exit(True);
  Result := False;
end;

function TPadWorld.StopsBulletAt(AScreen: Integer; AX, AY: Single): Boolean;
begin
  for var Pad in FPads do
    if (Pad.Screen = AScreen) and (Pad.Bullets = pbBlock) and
      not Pad.Behind and Pad.BodyHolds(AX, AY) then
      Exit(True);
  Result := False;
end;

function TPadWorld.Bodies(AScreen: Integer): TArray<TSdlFRect>;
begin
  Result := nil;
  for var Pad in FPads do
    if (Pad.Screen = AScreen) and not Pad.Behind then
      Result := Result + [Pad.Body];
end;

// A pad holding a corner of the body a step on: what the pilot's walls
// found there
function TPadWorld.PadStruck(AScreen: Integer; const ABlow: TPadBlow): TPad;
begin
  for var Pad in FPads do
  begin
    if (Pad.Screen <> AScreen) or Pad.Behind then
      Continue;
    var Struck := Pad.BodyHolds(ABlow.Left, ABlow.Top) or
      Pad.BodyHolds(ABlow.Right, ABlow.Top) or
      Pad.BodyHolds(ABlow.Left, ABlow.Bottom) or
      Pad.BodyHolds(ABlow.Right, ABlow.Bottom);
    if Struck then
      Exit(Pad);
  end;
  Result := nil;
end;

// Points a cell apart from ALeft to ARight at AY meet a wall, or the
// fence if one is given: every cell the row crosses is asked
function TPadWorld.RowShut(AScreen: Integer; ALeft, ARight, AY: Double;
  const AFence: TPadFence): Boolean;
begin
  for var i := 0 to Ceil((ARight - ALeft) / TileSize) do
  begin
    var X := Min(ALeft + i * TileSize, ARight);
    if FLevel.SolidAtPoint(AScreen, X, AY) then
      Exit(True);
    if Assigned(AFence) and AFence(X, AY) then
      Exit(True);
  end;
  Result := False;
end;

// The body moved ADX, ADY stays on the screen, out of the grid's walls
// and the fence, clear of every other pad of its screen; the room of its
// riders, a cell over the deck, stays out of the walls
function TPadWorld.RoomFor(const APad: TPad; ADX, ADY: Double;
  const AFence: TPadFence): Boolean;
begin
  var Left := APad.Left + ADX;
  var Right := APad.Right + ADX;
  var Deck := APad.Top + ADY;
  var OnScreen := (Left >= 0) and (Right <= ScreenWidth) and (Deck >= 0) and
    (Deck + TileSize <= ScreenHeight);
  if not OnScreen then
    Exit(False);

  // A cell deep each, the riders' room and the body are asked by their top
  // and bottom rows. The riders' room minds no fence: the lap is the
  // boss's, and he lies stunned while the pad is out.
  Left := Left + WallProbeInset;
  Right := Right - WallProbeInset;
  var Shut := RowShut(APad.Screen, Left, Right,
    Deck - TileSize + WallProbeInset, nil) or
    RowShut(APad.Screen, Left, Right, Deck - WallProbeInset, nil) or
    RowShut(APad.Screen, Left, Right, Deck + WallProbeInset, AFence) or
    RowShut(APad.Screen, Left, Right, Deck + TileSize - WallProbeInset, AFence);
  if Shut then
    Exit(False);

  for var Other in FPads do
    if (Other <> APad) and (Other.Screen = APad.Screen) and
      not Other.Behind and not APad.ClearOf(Other, ADX, ADY) then
      Exit(False);
  Result := True;
end;

// Unit by unit along the blow, a cell's worth at most, sliding along what
// stops one way of it. A pad with no room at all still rocks, and so does
// one on a path: its room is looked for where it stands, and the path
// would take it on from there. So does a pad of the group being rebuilt:
// knocked off its cell, it would cut into a pad landing next to it - and
// so does any other pad of that screen, which a flight was planned past.
procedure TPadWorld.Shove(AScreen: Integer; const ABlow: TPadBlow;
  const AFence: TPadFence);
begin
  var Pad := PadStruck(AScreen, ABlow);
  if Pad = nil then
    Exit;
  if Pad.Travels or FlyingOn(Pad.Screen) then
  begin
    Pad.Knock(0, 0, ABlow.Ticks);
    Exit;
  end;

  var WayX := ABlow.WayX;
  var WayY := ABlow.WayY;
  var KnockX: Double := 0;
  var KnockY: Double := 0;
  for var i := 1 to KnockReach do
    if RoomFor(Pad, KnockX + WayX, KnockY + WayY, AFence) then
    begin
      KnockX := KnockX + WayX;
      KnockY := KnockY + WayY;
    end
    else if RoomFor(Pad, KnockX + WayX, KnockY, AFence) then
      KnockX := KnockX + WayX
    else if RoomFor(Pad, KnockX, KnockY + WayY, AFence) then
      KnockY := KnockY + WayY
    else
      Break;
  Pad.Knock(KnockX, KnockY, ABlow.Ticks);
end;

function TPadWorld.FindWearer(const ATag: string;
  out AFailingLook: Boolean): TPad;
begin
  AFailingLook := False;
  for var Pad in FPads do
  begin
    if Pad.Tag = ATag then
      Exit(Pad);
    var OfItsLook := Pad.CanFail and (FailingRigTag(Pad.Tag) = ATag);
    if OfItsLook then
    begin
      AFailingLook := True;
      Exit(Pad);
    end;
  end;
  Result := nil;
end;

function TPadWorld.FindTagged(const ATag: string): TPad;
begin
  for var Pad in FPads do
    if Pad.Tag = ATag then
      Exit(Pad);
  Result := nil;
end;

function TPadWorld.Standing(AScreen: Integer): TArray<TPad>;
begin
  Result := [];
  for var Pad in FPads do
    if (Pad.Screen = AScreen) and not Pad.Dormant then
      Result := Result + [Pad];
end;

function TPadWorld.Drifters: TArray<TPad>;
begin
  Result := [];
  for var Pad in FPads do
    if Pad.Drifts then
      Result := Result + [Pad];
end;

function TPadWorld.FreeDrifter(AScreen, AWidth: Integer): TPad;
begin
  for var Pad in FPads do
    if Pad.Drifts and Pad.Dormant and (Pad.Screen = AScreen) and
      (Pad.Placement.Width = AWidth) then
      Exit(Pad);
  Result := nil;
end;

procedure TPadWorld.LetGoDrifters;
begin
  for var Pad in FPads do
    if Pad.Drifts then
      Pad.Doze;
end;

// Wholly past the left edge nobody stands on it: the screen's edge holds
// the hero. One still flying in from beyond the left edge is on its way.
procedure TPadWorld.LetGoPastLeft;
begin
  for var Pad in FPads do
    if Pad.Drifts and not Pad.Dormant and not Pad.Coming and
      (Pad.Right < 0) then
      Pad.Doze;
end;

// ---------------------------------------------------------------------------
// The rebuild
// ---------------------------------------------------------------------------

function TPadWorld.Rebuilding: Boolean;
begin
  Result := (FAsked.Group <> '') or (FFlyingGroup <> '');
end;

function TPadWorld.GroupFlying(const ATag: string): Boolean;
begin
  for var Pad in MembersOf(ATag) do
    if Pad.Flying then
      Exit(True);
  Result := False;
end;

function TPadWorld.GroupKnocked(const AGroup: string): Boolean;
begin
  for var Pad in MembersOf(AGroup) do
    if Pad.Knocked then
      Exit(True);
  Result := False;
end;

// A group of the screen is being rebuilt
function TPadWorld.FlyingOn(AScreen: Integer): Boolean;
begin
  for var Pad in MembersOf(FFlyingGroup) do
    if Pad.Screen = AScreen then
      Exit(True);
  Result := False;
end;

// In file order; none for ''
function TPadWorld.MembersOf(const ATag: string): TArray<TPad>;
begin
  Result := [];
  if ATag = '' then
    Exit;
  for var Pad in FPads do
    if Pad.Group = ATag then
      Result := Result + [Pad];
end;

procedure TPadWorld.TakeAsk(const AAsk: TRebuildAsk);
begin
  if Rebuilding or (Length(MembersOf(AAsk.Group)) = 0) then
    Exit;
  FAsked := AAsk;
end;

procedure TPadWorld.RequestRebuild(const AGroup: string;
  const ALoad: TPadLoad; const ARelease: TPadRelease;
  const ATraffic: TPadTraffic);
var
  Ask: TRebuildAsk;
begin
  Ask := Default(TRebuildAsk);
  Ask.Group := AGroup;
  Ask.Load := ALoad;
  Ask.Release := ARelease;
  Ask.Traffic := ATraffic;
  TakeAsk(Ask);
end;

procedure TPadWorld.RequestRestore(const AGroup: string;
  const ALoad: TPadLoad; const ARelease: TPadRelease;
  const APace: TFlightPace);
var
  Ask: TRebuildAsk;
begin
  Ask := Default(TRebuildAsk);
  Ask.Group := AGroup;
  Ask.Load := ALoad;
  Ask.Release := ARelease;
  Ask.Restore := True;
  Ask.Pace := APace;
  TakeAsk(Ask);
end;

// On the group's screen, once no pad of it is knocked - a knock is over
// with the boss's stun, before he flies the lap again
procedure TPadWorld.StartAskedRebuild(AScreen: Integer);
begin
  if FAsked.Group = '' then
    Exit;
  for var Pad in MembersOf(FAsked.Group) do
    if (Pad.Screen <> AScreen) or Pad.Knocked then
      Exit;
  for var Group in FLevel.PadGroups do
    if Group.Tag = FAsked.Group then
      StartRebuild(Group);
  FAsked := Default(TRebuildAsk);
end;

procedure TPadWorld.StartRebuild(const AGroup: TPadGroup);
var
  Flights: TPadFlights;
  Planned: Boolean;
begin
  var Members := MembersOf(AGroup.Tag);
  if FAsked.Restore then
    Planned := TryPlanRestore(AGroup, Members, Flights)
  else
    Planned := TryPlanRebuild(AGroup, Members, Flights);
  if not Planned then
    Exit;
  // A pad that stays on its cell is in no flight: it bobs on, its jets
  // idle
  for var i := 0 to High(Members) do
    if not Flights[i].Idle then
      Members[i].Fly(Flights[i]);
  FFlyingGroup := AGroup.Tag;
end;

// The screen's pads outside the group, as ground to jump from
function TPadWorld.StillSpans(const AGroup: TPadGroup): TPadSpans;
begin
  Result := [];
  for var Pad in FPads do
  begin
    if (Pad.Screen <> AGroup.Screen) or (Pad.Group = AGroup.Tag) then
      Continue;
    var Span: TPadSpan;
    Span.Left := Pad.Placement.X div TileSize;
    Span.Right := (Pad.Placement.X + Pad.Placement.Width - 1) div TileSize;
    Span.Row := Pad.Placement.Y div TileSize;
    Result := Result + [Span];
  end;
end;

function CellOfPlace(AX, AY: Double): TPadCell;
begin
  Result.Col := Round(AX / TileSize);
  Result.Row := Round(AY / TileSize);
end;

// The body of a pad with its top-left corner at AX, AY lies in the zone
function InsideZone(const AZone: TPadZone; AX, AY: Double): Boolean;
begin
  Result := (AX >= AZone.Left * TileSize) and (AX <= AZone.Right * TileSize) and
    (AY >= AZone.Top * TileSize) and (AY <= AZone.Bottom * TileSize);
end;

function CellsInZone(const ACells: TPadCells; const AZone: TPadZone): Boolean;
begin
  for var Cell in ACells do
  begin
    var Inside := InRange(Cell.Col, AZone.Left, AZone.Right) and
      InRange(Cell.Row, AZone.Top, AZone.Bottom);
    if not Inside then
      Exit(False);
  end;
  Result := True;
end;

// The body of a pad with its top-left corner at AX, AY cuts into a wall
// or lies flush on one: a pad skimming the ground would sweep through
// whoever stands there
function TPadWorld.GroundShut(AScreen: Integer; AX, AY: Double): Boolean;
begin
  var Left := AX + WallProbeInset;
  var Right := AX + TileSize - WallProbeInset;
  Result := RowShut(AScreen, Left, Right, AY + WallProbeInset, nil) or
    RowShut(AScreen, Left, Right, AY + TileSize - WallProbeInset, nil) or
    RowShut(AScreen, Left, Right, AY + TileSize + WallProbeInset, nil);
end;

// What bars a flight of the group besides its pads. In the zone nothing
// does - the level keeps it clear. Out of it the ground bars every
// flight, and the traffic the rebuild was asked to mind the ones in
// front: in the depth a pad passes behind it.
function TPadWorld.FlightBarOf(const AGroup: TPadGroup): TFlightBar;
begin
  var Screen := AGroup.Screen;
  var Zone := AGroup.Zone;
  var Traffic: TPadTraffic := FAsked.Traffic;
  Result :=
    function(ATick: Integer; AX, AY: Double; ADeep: Boolean): Boolean
    begin
      if InsideZone(Zone, AX, AY) then
        Exit(False);
      if GroundShut(Screen, AX, AY) then
        Exit(True);
      Result := not ADeep and Assigned(Traffic) and Traffic(ATick, AX, AY);
    end;
end;

function FileCellsOf(const AMembers: TArray<TPad>): TPadCells;
begin
  SetLength(Result, Length(AMembers));
  for var i := 0 to High(AMembers) do
    Result[i] := CellOfPlace(AMembers[i].Placement.X, AMembers[i].Placement.Y);
end;

function TPadWorld.GroupRestored(const AGroup: string): Boolean;
begin
  for var Pad in MembersOf(AGroup) do
  begin
    var OnPlace := (Pad.HomeLeft = Pad.Placement.X) and
      (Pad.HomeTop = Pad.Placement.Y);
    if Pad.Flying or not OnPlace then
      Exit(False);
  end;
  Result := True;
end;

// What the asked rebuild tells a plan of the group's pads as they stand:
// all but where they fly to and how briskly
function TPadWorld.BriefOf(const AGroup: TPadGroup;
  const AMembers: TArray<TPad>): TFlightBrief;
begin
  SetLength(Result.Start, Length(AMembers));
  SetLength(Result.Loaded, Length(AMembers));
  // Zeros when nobody holds the pads back: all free at the start
  SetLength(Result.Release, Length(AMembers));
  for var i := 0 to High(AMembers) do
  begin
    var Pad := AMembers[i];
    Result.Start[i] := CellOfPlace(Pad.HomeLeft, Pad.HomeTop);
    Result.Loaded[i] := Assigned(FAsked.Load) and FAsked.Load(Pad);
    if Assigned(FAsked.Release) then
      Result.Release[i] := FAsked.Release(Result.Start[i]);
  end;
  Result.Bar := FlightBarOf(AGroup);
end;

// Formations thrown until one is judged, assigned and flown; past the
// last throw the level file's formation - when the file keeps the whole
// group in the zone -, with the same rules for the assignment and the
// flights. False - no rebuild this time.
function TPadWorld.TryPlanRebuild(const AGroup: TPadGroup;
  const AMembers: TArray<TPad>; out AFlights: TPadFlights): Boolean;
var
  Cells: TPadCells;
begin
  var Brief := BriefOf(AGroup, AMembers);
  Brief.Pace := BriskPace;
  var Launch := LaunchSpans(FLevel, AGroup, StillSpans(AGroup));
  for var Throw := 1 to MaxThrows do
  begin
    var Judged := TryThrowFormation(FDice, AGroup, Length(AMembers), Cells) and
      JudgeFormation(Cells, AGroup, Launch, FReach);
    var Flown := Judged and
      TryAssignFormation(FDice, Brief.Start, Cells, AGroup, Brief.Target) and
      TryPlanFlights(FDice, Brief, AFlights);
    if Flown then
      Exit(True);
  end;
  var FileCells := FileCellsOf(AMembers);
  Result := CellsInZone(FileCells, AGroup.Zone) and
    TryAssignFormation(FDice, Brief.Start, FileCells, AGroup, Brief.Target) and
    TryPlanFlights(FDice, Brief, AFlights);
end;

// Every pad to its own place of the level file. False - nothing flies
// this time: a pad found no way.
function TPadWorld.TryPlanRestore(const AGroup: TPadGroup;
  const AMembers: TArray<TPad>; out AFlights: TPadFlights): Boolean;
begin
  var Brief := BriefOf(AGroup, AMembers);
  Brief.Target := FileCellsOf(AMembers);
  Brief.Pace := FAsked.Pace;
  Result := TryPlanFlights(FDice, Brief, AFlights);
end;

procedure TPadWorld.ParkGroups;
begin
  for var Group in FLevel.PadGroups do
  begin
    if not Group.Parked then
      Continue;
    for var Pad in MembersOf(Group.Tag) do
      Pad.Park(PadParkedTop);
  end;
end;

// ---------------------------------------------------------------------------
// The carousels
// ---------------------------------------------------------------------------

// In file order; none for ''
function TPadWorld.RidersOf(const ACarousel: string): TArray<TPad>;
begin
  Result := [];
  if ACarousel = '' then
    Exit;
  for var Pad in FPads do
    if Pad.Placement.Carousel = ACarousel then
      Result := Result + [Pad];
end;

function AllOnSlots(const APads: TArray<TPad>): Boolean;
begin
  for var Pad in APads do
    if Pad.OrbitPhase <> opOnSlot then
      Exit(False);
  Result := Length(APads) > 0;
end;

// Together: a pad that set off round the track alone would be a chase for
// the rest, not a landing
procedure TPadWorld.TurnLandedCarousels;
begin
  for var Carousel in FLevel.Carousels do
  begin
    var Riders := RidersOf(Carousel.Tag);
    if not AllOnSlots(Riders) then
      Continue;
    for var Pad in Riders do
      Pad.StartTurning;
  end;
end;

function TPadWorld.TryFlyInCarousel(const ATag: string): Boolean;
var
  Carousel: TCarousel;
begin
  Result := TryFindCarousel(FLevel.Carousels, ATag, Carousel);
  if not Result then
    Exit;
  for var Pad in RidersOf(ATag) do
    Pad.Land;
end;

function TPadWorld.CarouselLanding: Boolean;
begin
  for var Pad in FPads do
    if Pad.OrbitPhase in [opLanding, opOnSlot] then
      Exit(True);
  Result := False;
end;

// Each with dice of its own, new for every try
function TPadWorld.TryLaunchFlock(const AFlock: string): Boolean;
begin
  Result := False;
  for var Pad in FPads do
  begin
    var OfFlock := Pad.Placement.Stray.Strays and
      (Pad.Placement.Stray.Flock = AFlock);
    if not OfFlock then
      Continue;
    Pad.Launch(Cardinal(Trunc(FDice.NextUnit * MaxInt)));
    Result := True;
  end;
end;

function TPadWorld.TryDismissFlock(const AFlock: string): Boolean;
begin
  Result := False;
  for var Pad in FPads do
  begin
    var OfFlock := Pad.Placement.Stray.Strays and
      (Pad.Placement.Stray.Flock = AFlock);
    if not OfFlock then
      Continue;
    Pad.Dismiss;
    Result := True;
  end;
end;

// Every order as likely as another
function TPadWorld.Shuffled(const APads: TArray<TPad>): TArray<TPad>;
begin
  Result := Copy(APads);
  for var i := High(Result) downto 1 do
  begin
    var Other := Min(i, Trunc(FDice.NextUnit * (i + 1)));
    var Pad := Result[i];
    Result[i] := Result[Other];
    Result[Other] := Pad;
  end;
end;

// All break at once on the halt, so a pad over another keeps the gap of
// their slots as the clock runs down
function TPadWorld.TryBreakCarousel(const ATag: string; AHaltSeconds,
  AStepSeconds: Single): Boolean;
var
  Carousel: TCarousel;
begin
  Result := TryFindCarousel(FLevel.Carousels, ATag, Carousel) and
    Carousel.Failing.Breaks;
  if not Result then
    Exit;
  var HaltTicks := Round(AHaltSeconds * LogicTicksPerSecond);
  var Riders := Shuffled(RidersOf(ATag));
  for var i := 0 to High(Riders) do
    Riders[i].BreakDown(HaltTicks,
      HaltTicks + Round(i * AStepSeconds * LogicTicksPerSecond));
end;

// ---------------------------------------------------------------------------
// The banks of shelves
// ---------------------------------------------------------------------------

// In file order; none for ''
function TPadWorld.BankOf(const ABank: string): TArray<TPad>;
begin
  Result := [];
  if ABank = '' then
    Exit;
  for var Pad in FPads do
    if Pad.Placement.Shelf.InBank(ABank) then
      Result := Result + [Pad];
end;

// The lower the key, the sooner the shelf is told
function BankKey(const APad: TPad; AOrder: TBankOrder; AHeroX: Double): Double;
begin
  var Place := APad.Placement;
  case AOrder of
    boLeft:
      Result := Place.X;
    boRight:
      Result := -Place.X;
    boUp:
      Result := -Place.Y;
    boDown:
      Result := Place.Y;
    boToHero:
      Result := -Abs(Place.X + Place.Width / 2 - AHeroX);
  else
    Result := 0;
  end;
end;

// Sorted by the key; shelves with one key keep the file's order
function TPadWorld.OrderedBank(const ABank: string; AOrder: TBankOrder;
  AHeroX: Double): TArray<TPad>;
begin
  Result := BankOf(ABank);
  for var i := 1 to High(Result) do
  begin
    var Pad := Result[i];
    var Key := BankKey(Pad, AOrder, AHeroX);
    var Slot := i;
    while (Slot > 0) and (BankKey(Result[Slot - 1], AOrder, AHeroX) > Key) do
    begin
      Result[Slot] := Result[Slot - 1];
      Dec(Slot);
    end;
    Result[Slot] := Pad;
  end;
end;

// The wait the program adds to the shelf at AIndex of the order: every
// other shelf of an alternation waits out a turn out and a slide, so it
// goes in as its neighbours come out; a shelf of a blink waits a time
// within one round of its own
function TPadWorld.ProgramWait(const APad: TPad; AIndex: Integer;
  const ACommand: TShelfCommand): Integer;
begin
  Result := 0;
  if ACommand.Call <> scWake then
    Exit;
  var Run := ACommand.Run;
  var SlideTicks := Max(1,
    Round(APad.Placement.Shelf.SlideSeconds * LogicTicksPerSecond));
  var OutTicks := Round(Run.OutSeconds * LogicTicksPerSecond);
  var InTicks := Round(Run.InSeconds * LogicTicksPerSecond);
  case Run.Kind of
    pgAlternate:
      if Odd(AIndex) then
        Result := OutTicks + SlideTicks;
    pgBlink:
      Result := Trunc(FDice.NextUnit * (OutTicks + InTicks + 2 * SlideTicks));
  end;
end;

// ACount of the shelves, in their order: each is taken with the odds of
// the places left among the shelves left, so every set of ACount is as
// likely as another. All of them for 0 or for no fewer than they are.
function TPadWorld.Picked(const AShelves: TArray<TPad>;
  ACount: Integer): TArray<TPad>;
begin
  if (ACount = 0) or (ACount >= Length(AShelves)) then
    Exit(AShelves);
  Result := [];
  var PlacesLeft := ACount;
  for var i := 0 to High(AShelves) do
  begin
    var ShelvesLeft := Length(AShelves) - i;
    if FDice.NextUnit * ShelvesLeft < PlacesLeft then
    begin
      Result := Result + [AShelves[i]];
      Dec(PlacesLeft);
    end;
  end;
end;

procedure TPadWorld.TellBank(const ABank: string;
  const ACommand: TShelfCommand; const ATelling: TBankTelling;
  AHeroX: Double);
begin
  var Shelves := Picked(OrderedBank(ABank, ATelling.Order, AHeroX),
    ATelling.Pick);
  for var i := 0 to High(Shelves) do
  begin
    var Stagger := Round(i * ATelling.StepSeconds * LogicTicksPerSecond);
    Shelves[i].TellShelf(ACommand,
      Stagger + ProgramWait(Shelves[i], i, ACommand));
  end;
end;

function TPadWorld.TryPickBankMiddle(const ABank: string;
  out AX: Double): Boolean;
begin
  Result := TryPickBankMiddle(ABank, 0, AX);
end;

// A medkit over a shelf about to go into the wall falls into the pit; the
// side is a wish, not a must
function TPadWorld.TryPickBankMiddle(const ABank: string; ASide: Integer;
  out AX: Double): Boolean;
begin
  AX := 0;
  var Shelves: TArray<TPad> := [];
  for var Shelf in BankOf(ABank) do
    if Shelf.MeantOut then
      Shelves := Shelves + [Shelf];
  if Length(Shelves) = 0 then
    Shelves := BankOf(ABank);
  var OnSide: TArray<TPad> := [];
  for var Shelf in Shelves do
  begin
    var Middle := Shelf.Placement.X + Shelf.Placement.Width / 2;
    var Left := Middle < ScreenWidth / 2;
    if ((ASide < 0) and Left) or ((ASide > 0) and not Left) then
      OnSide := OnSide + [Shelf];
  end;
  if Length(OnSide) > 0 then
    Shelves := OnSide;
  Result := Length(Shelves) > 0;
  if not Result then
    Exit;
  var Index := Min(High(Shelves), Trunc(FDice.NextUnit * Length(Shelves)));
  var Place := Shelves[Index].Placement;
  AX := Place.X + Place.Width / 2;
end;

// ---------------------------------------------------------------------------
// The picture
// ---------------------------------------------------------------------------

procedure TPadWorld.Draw(AScreen: Integer; AAlpha: Single;
  ALayer: TPadLayer);
begin
  for var Pad in FPads do
  begin
    if Pad.Screen <> AScreen then
      Continue;
    var Layer := plFront;
    if Pad.Depth(AAlpha) > 0 then
      Layer := plDeep;
    if Layer = ALayer then
      Pad.Draw(FSprites, AAlpha);
  end;
end;

end.
