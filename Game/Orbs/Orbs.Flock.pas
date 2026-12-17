{
  Orbs.Flock - the orbs: small lights that fly by a formula, not by
  ballistics, and take no notice of matter - no wall stops one, no floor
  bursts it. An orb is a white-hot point in a glow of its element's
  color, breathing; it is drawn in code, there is no picture of it. The
  orb of a dark element is the negative: a black hole as big as a light
  orb, with a light rim and a thick halo about it.

  The flock keeps the orbs in the order their owner gave them and knows
  the three ways an orb ends: it implodes when its time is up, goes to
  dust when it strikes and is simply released when it has nowhere left to
  be. Where an orb is the flock does not decide: the
  owner moves every one of its orbs each tick by its own formula. It
  draws, too, the mark a face of matter keeps where an orb came out of
  it.

  An orb has a depth, and the flock draws in two layers about the hero:
  the marks and the orbs of a depth below zero go behind him, the rest of
  the orbs and the dust go in front. An owner that knows no depth draws
  both layers in one call.

  The look only: what an orb strikes, and what that costs, is the game's.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Orbs.Flock;
{$I ..\..\Moon2D.inc}

interface

uses
  System.Generics.Collections, Sdl2.Core, Render.Brush, Effects.Emitter,
  Levels.Dynamics;

type
  // The element the orbs are made of
  TOrbTint = record
    Core: TRgb; // the white-hot point; the body of a dark orb
    Glow: TRgb;
    // The body is drawn over the world, not added to it: a black hole
    Dark: Boolean;
  end;

  // Imploding: drawing into its point. Gone: dropped at the flock's next
  // tick.
  TOrbState = (osAlive, osImploding, osGone);

  // The two passes of a flock's drawing about the hero
  TOrbLayer = (olBehind, olInFront);

  TOrb = class
  private
    FX, FY: Single;
    // Where it stood as the flock's tick began: its way this tick ends at
    // FX, FY
    FLastX, FLastY: Single;
    // What MoveTo has carried the orb by since the flock's tick: drawn
    // on ahead between ticks
    FStepX, FStepY: Single;
    FSize: Single;
    FLevel: Single;
    FDepth: Single;
    FAge: Integer;
    FBreath: Single; // where in its breath the orb was born, 0..1
    FState: TOrbState;
    FImplodeAge: Integer;
    FArmed: Boolean;
    procedure GrowOlder;
  public
    // In screen units; at full size and light, armed, in front of the hero
    constructor Create(AX, AY: Single);
    // Where the owner's formula puts the orb this tick
    procedure MoveTo(AX, AY: Single);
    // The same for an orb that keeps beside a body drawn where the tick
    // left it, the hero: the body's step of this tick is no part of what
    // the orb is drawn on ahead by, or it would tremble against the body
    procedure MoveBeside(AX, AY, ABodyStepX, ABodyStepY: Single);
    // The orb is at once where this tick has put it: nothing of the move
    // is drawn on ahead. For a leap, which is no flight.
    procedure Arrive;

    property X: Single read FX;
    property Y: Single read FY;
    // Where it stood as the flock's tick began - where it was born, for one
    // born since, and where it is, for one that leapt: what it struck on
    // its way is met along the stretch from here to X, Y
    property LastX: Single read FLastX;
    property LastY: Single read FLastY;
    // Shares of the full size and light, 0..1: an orb coming into being
    property Size: Single read FSize write FSize;
    property Level: Single read FLevel write FLevel;
    // Below zero the orb is drawn behind the hero. The flock only picks
    // the layer by it: the owner sets Size and Level to suit the depth.
    property Depth: Single read FDepth write FDepth;
    property Age: Integer read FAge; // ticks
    property State: TOrbState read FState;
    // An orb not armed strikes nothing: the game passes it by. One still
    // on its way out of matter.
    property Armed: Boolean read FArmed write FArmed;
  end;

  TOrbFlock = class
  private
    FOrbs: TObjectList<TOrb>;
    FDust: TParticleSwarm;
    FMarks: TParticleSwarm;
    FTint: TOrbTint;
    // Own stream, not Random: that one feeds the boss spawn table
    FRandom: TXorShift;
    procedure ThrowDust(AX, AY: Single);
    procedure DrawOrb(const ACanvas: TDynamicCanvas; const AOrb: TOrb;
      AOrigin: TSdlPoint; AAlpha: Single);
    procedure DrawDarkBody(const ACanvas: TDynamicCanvas; ACenterX, ACenterY,
      ASize, ABreath, ALevel: Single);
    procedure DrawDust(const ACanvas: TDynamicCanvas; AOrigin: TSdlPoint;
      AAlpha: Single);
    procedure DrawMarks(const ACanvas: TDynamicCanvas; AOrigin: TSdlPoint;
      AAlpha: Single);
  public
    constructor Create(const ATint: TOrbTint);
    destructor Destroy; override;
    // The flock owns the orb from here on
    procedure Add(const AOrb: TOrb);
    // The same, into the owner's order: before the orb at AIndex
    procedure Insert(AIndex: Integer; const AOrb: TOrb);
    // The orb's time is up: it draws into its point and is gone
    procedure Implode(const AOrb: TOrb);
    // The orb has struck: gone at once, dust where it was
    procedure Spend(const AOrb: TOrb);
    // The orb is no more and leaves nothing: gone at once, no dust
    procedure Release(const AOrb: TOrb);
    // Matter gives an orb up at the point of a face: a streak of light
    // runs out along the face and fades. The normal - a unit out of the
    // face, along one axis.
    procedure MarkFace(AX, AY, ANormalX, ANormalY: Single);
    // First in the owner's tick, before it moves its orbs: an orb not
    // moved after this stands still
    procedure Tick;
    // The frame the flock flies in has become another, this far off - a
    // door: orbs and dust are there at once, nothing is drawn flying. The
    // marks stay behind with their faces.
    procedure Shift(AStepX, AStepY: Single);
    // AOrigin - the shake of the layer the orbs fly in. Both layers, the
    // one behind and then the one in front: for an owner whose orbs have
    // no depth.
    procedure Draw(const ACanvas: TDynamicCanvas; AOrigin: TSdlPoint;
      AAlpha: Single);
    // One of the two passes about the hero: the marks and the orbs behind
    // him, or the rest of the orbs and the dust
    procedure DrawLayer(const ACanvas: TDynamicCanvas; AOrigin: TSdlPoint;
      AAlpha: Single; ALayer: TOrbLayer);
    procedure Clear;
    // The imploding and the gone among them, until Tick drops the gone
    property Orbs: TObjectList<TOrb> read FOrbs;
    // Read as the flock draws: a new element shows on every orb at once,
    // the dust and the marks with them
    property Tint: TOrbTint read FTint write FTint;
  end;

const
  IceOrbTint: TOrbTint = (Core: (R: 238; G: 250; B: 255);
    Glow: (R: 88; G: 200; B: 255); Dark: False);
  // The colors of the moon burst (Orbs.Burst)
  MoonOrbTint: TOrbTint = (Core: (R: 6; G: 0; B: 14);
    Glow: (R: 225; G: 212; B: 255); Dark: True);

implementation

uses
  Render.Glow;

const
  // Units across at full size: the halo, the body of light inside it,
  // the point
  HaloAcross = 11;
  BodyAcross = 5.6;
  CoreAcross = 3.6;
  HaloLevel = 0.5;
  BodyLevel = 0.9;
  // A dark orb, as big to the eye as a light orb: the halo, the thick of
  // it at the body, the light rim and the black body. The point glow is
  // seen over about half its size, the disc over all of it - so the rim
  // is about the core and the body of a light orb as they are seen, and
  // the glow about it shows
  DarkHaloAcross = 11;
  DarkThickAcross = 6.5;
  DarkRimAcross = 3.8;
  DarkBodyAcross = 2.9;
  DarkHaloLevel = 0.6;
  DarkThickLevel = 0.9;
  // The halo swells and shrinks by this share of its size
  BreathDepth = 0.12;
  BreathTicks = 57;

  ImplodeTicks = 9;
  // Of its light an imploding orb keeps this share to the last
  ImplodeLevelKept = 0.5;
  // The flash of an implosion, units across: at its start and end, and
  // what its height adds
  ImplodeFlashAcross = 4;
  ImplodeFlashSwell = 10;
  ImplodeFlashLevel = 0.9;

  DustMotes = 7;
  DustSlowSpeed = 0.3; // units a tick
  DustFastSpeed = 1.4;
  DustSpeedKept = 0.9; // each tick
  DustLifeMin = 13; // ticks
  DustLifeMax = 23;
  DustAcross = 3.2;
  DustLevel = 0.9;

  MarkTicks = 12;
  // The streak, in units: its length at first and what it grows by, and
  // its width. The glow thins out toward its edges: what the eye takes
  // for the streak is half of each.
  MarkStreakLength = 20;
  MarkStreakGrowth = 36;
  MarkStreakWidth = 1.6;
  MarkStreakLevel = 0.8;
  // The breath of light over the point, units across at first
  MarkPuffAcross = 8.7;
  MarkPuffLevel = 0.5;
  // TParticle.Shape of a mark: on a floor or a ceiling the streak runs
  // across, on a wall up and down
  LyingMark = 0;
  StandingMark = 1;

  DiceSeed = $4F726273; // "Orbs"

// ---------------------------------------------------------------------------
// TOrb
// ---------------------------------------------------------------------------

constructor TOrb.Create(AX, AY: Single);
begin
  inherited Create;
  FX := AX;
  FY := AY;
  FLastX := AX;
  FLastY := AY;
  FSize := 1;
  FLevel := 1;
  FArmed := True;
end;

procedure TOrb.MoveTo(AX, AY: Single);
begin
  FStepX := FStepX + AX - FX;
  FStepY := FStepY + AY - FY;
  FX := AX;
  FY := AY;
end;

procedure TOrb.MoveBeside(AX, AY, ABodyStepX, ABodyStepY: Single);
begin
  MoveTo(AX, AY);
  FStepX := FStepX - ABodyStepX;
  FStepY := FStepY - ABodyStepY;
end;

procedure TOrb.Arrive;
begin
  FStepX := 0;
  FStepY := 0;
  FLastX := FX;
  FLastY := FY;
end;

procedure TOrb.GrowOlder;
begin
  Inc(FAge);
  FStepX := 0;
  FStepY := 0;
  FLastX := FX;
  FLastY := FY;
  if FState <> osImploding then
    Exit;

  Inc(FImplodeAge);
  if FImplodeAge >= ImplodeTicks then
    FState := osGone;
end;

// ---------------------------------------------------------------------------
// TOrbFlock
// ---------------------------------------------------------------------------

constructor TOrbFlock.Create(const ATint: TOrbTint);
begin
  inherited Create;
  FOrbs := TObjectList<TOrb>.Create(True);
  FDust := TParticleSwarm.Create;
  FMarks := TParticleSwarm.Create;
  FTint := ATint;
  FRandom.Seed := DiceSeed;
end;

destructor TOrbFlock.Destroy;
begin
  FMarks.Free;
  FDust.Free;
  FOrbs.Free;
  inherited;
end;

procedure TOrbFlock.Add(const AOrb: TOrb);
begin
  Insert(FOrbs.Count, AOrb);
end;

procedure TOrbFlock.Insert(AIndex: Integer; const AOrb: TOrb);
begin
  AOrb.FBreath := FRandom.NextUnit;
  FOrbs.Insert(AIndex, AOrb);
end;

procedure TOrbFlock.Implode(const AOrb: TOrb);
begin
  if AOrb.FState <> osAlive then
    Exit;
  AOrb.FState := osImploding;
  AOrb.FImplodeAge := 0;
end;

procedure TOrbFlock.Spend(const AOrb: TOrb);
begin
  if AOrb.FState = osGone then
    Exit;
  AOrb.FState := osGone;
  ThrowDust(AOrb.FX, AOrb.FY);
end;

procedure TOrbFlock.Release(const AOrb: TOrb);
begin
  AOrb.FState := osGone;
end;

procedure TOrbFlock.MarkFace(AX, AY, ANormalX, ANormalY: Single);
var
  Mark: TParticle;
begin
  Mark := Default(TParticle);
  Mark.X := AX;
  Mark.Y := AY;
  Mark.Life := MarkTicks;
  // A face runs across its normal
  Mark.Shape := LyingMark;
  if ANormalX <> 0 then
    Mark.Shape := StandingMark;
  FMarks.Add(Mark);
end;

procedure TOrbFlock.ThrowDust(AX, AY: Single);
var
  Mote: TParticle;
begin
  Mote := Default(TParticle);
  Mote.X := AX;
  Mote.Y := AY;
  for var i := 1 to DustMotes do
  begin
    var Heading: Single := FRandom.NextUnit * 2 * Pi;
    var Speed: Single := DustSlowSpeed +
      FRandom.NextUnit * (DustFastSpeed - DustSlowSpeed);
    Mote.SpeedX := Cos(Heading) * Speed;
    Mote.SpeedY := Sin(Heading) * Speed;
    Mote.Life := DustLifeMin +
      Trunc(FRandom.NextUnit * (DustLifeMax - DustLifeMin + 1));
    FDust.Add(Mote);
  end;
end;

procedure TOrbFlock.Tick;
begin
  for var i := FOrbs.Count - 1 downto 0 do
  begin
    FOrbs[i].GrowOlder;
    if FOrbs[i].FState = osGone then
      FOrbs.Delete(i);
  end;
  FDust.Advance(DustSpeedKept, 0, 0);
  FMarks.Advance(1, 0, 0);
end;

procedure TOrbFlock.Shift(AStepX, AStepY: Single);
begin
  for var Orb in FOrbs do
  begin
    Orb.FX := Orb.FX + AStepX;
    Orb.FY := Orb.FY + AStepY;
    Orb.FLastX := Orb.FLastX + AStepX;
    Orb.FLastY := Orb.FLastY + AStepY;
  end;
  // The swarm shifts its frame the other way: what flies stays put
  FDust.ShiftFrame(-AStepX, -AStepY);
  FMarks.Clear;
end;

// 0 for an orb that is not imploding, up to 1 at its last moment
function ImplodedShare(const AOrb: TOrb; AAlpha: Single): Single;
begin
  Result := 0;
  if AOrb.FState <> osImploding then
    Exit;
  Result := (AOrb.FImplodeAge + AAlpha) / ImplodeTicks;
  if Result > 1 then
    Result := 1;
end;

procedure TOrbFlock.DrawOrb(const ACanvas: TDynamicCanvas; const AOrb: TOrb;
  AOrigin: TSdlPoint; AAlpha: Single);
begin
  var CenterX: Single := AOrigin.X + AOrb.FX + AOrb.FStepX * AAlpha;
  var CenterY: Single := AOrigin.Y + AOrb.FY + AOrb.FStepY * AAlpha;
  var Imploded := ImplodedShare(AOrb, AAlpha);
  var Size: Single := AOrb.FSize * (1 - Imploded);
  var Level: Single := AOrb.FLevel *
    (1 - (1 - ImplodeLevelKept) * Imploded);

  if Imploded > 0 then
  begin
    // The core of a dark orb is black: added, it would be no flash
    var FlashTint := FTint.Core;
    if FTint.Dark then
      FlashTint := FTint.Glow;
    var Height: Single := Sin(Pi * Imploded);
    DrawGlow(ACanvas.Renderer, ACanvas.PointGlow, CenterX, CenterY,
      ImplodeFlashAcross + ImplodeFlashSwell * Height, FlashTint,
      ImplodeFlashLevel * Height * AOrb.FLevel);
  end;

  var Breath: Single := 1 + BreathDepth *
    Sin(2 * Pi * ((AOrb.FAge + AAlpha) / BreathTicks + AOrb.FBreath));
  if FTint.Dark then
  begin
    DrawDarkBody(ACanvas, CenterX, CenterY, Size, Breath, Level);
    Exit;
  end;
  DrawGlow(ACanvas.Renderer, ACanvas.PointGlow, CenterX, CenterY,
    HaloAcross * Size * Breath, FTint.Glow, HaloLevel * Level);
  DrawGlow(ACanvas.Renderer, ACanvas.PointGlow, CenterX, CenterY,
    BodyAcross * Size, FTint.Glow, BodyLevel * Level);
  DrawGlow(ACanvas.Renderer, ACanvas.PointGlow, CenterX, CenterY,
    CoreAcross * Size, FTint.Core, Level);
end;

// The halo first, the black body last: the body is drawn over its own
// light, and the rim is what of the light disc it leaves
procedure TOrbFlock.DrawDarkBody(const ACanvas: TDynamicCanvas; ACenterX,
  ACenterY, ASize, ABreath, ALevel: Single);
begin
  DrawGlow(ACanvas.Renderer, ACanvas.PointGlow, ACenterX, ACenterY,
    DarkHaloAcross * ASize * ABreath, FTint.Glow, DarkHaloLevel * ALevel);
  DrawGlow(ACanvas.Renderer, ACanvas.PointGlow, ACenterX, ACenterY,
    DarkThickAcross * ASize, FTint.Glow, DarkThickLevel * ALevel);
  DrawGlow(ACanvas.Renderer, ACanvas.DiscGlow, ACenterX, ACenterY,
    DarkRimAcross * ASize, White, ALevel);
  DrawGlow(ACanvas.Renderer, ACanvas.DiscShade, ACenterX, ACenterY,
    DarkBodyAcross * ASize, FTint.Core, ALevel);
end;

procedure TOrbFlock.DrawDust(const ACanvas: TDynamicCanvas;
  AOrigin: TSdlPoint; AAlpha: Single);
begin
  for var i := 0 to FDust.Count - 1 do
  begin
    var Mote := FDust[i];
    var Fade: Single := 1 - (Mote.Age + AAlpha) / Mote.Life;
    DrawGlow(ACanvas.Renderer, ACanvas.PointGlow,
      AOrigin.X + Mote.X + Mote.SpeedX * AAlpha,
      AOrigin.Y + Mote.Y + Mote.SpeedY * AAlpha,
      DustAcross, FTint.Glow, DustLevel * Fade);
  end;
end;

// The streak of a mark ASpent of the way through its life, 0..1
function MarkStreak(const AMark: TParticle; AOrigin: TSdlPoint;
  ASpent: Single): TSdlFRect;
begin
  Result.W := MarkStreakLength + MarkStreakGrowth * ASpent;
  Result.H := MarkStreakWidth;
  if AMark.Shape = StandingMark then
  begin
    Result.H := Result.W;
    Result.W := MarkStreakWidth;
  end;
  Result.X := AOrigin.X + AMark.X - Result.W / 2;
  Result.Y := AOrigin.Y + AMark.Y - Result.H / 2;
end;

procedure TOrbFlock.DrawMarks(const ACanvas: TDynamicCanvas;
  AOrigin: TSdlPoint; AAlpha: Single);
begin
  for var i := 0 to FMarks.Count - 1 do
  begin
    var Mark := FMarks[i];
    var Spent: Single := (Mark.Age + AAlpha) / Mark.Life;
    var Fade: Single := 1 - Spent;
    DrawGlowRect(ACanvas.Renderer, ACanvas.PointGlow,
      MarkStreak(Mark^, AOrigin, Spent), FTint.Glow, MarkStreakLevel * Fade);
    DrawGlow(ACanvas.Renderer, ACanvas.PointGlow, AOrigin.X + Mark.X,
      AOrigin.Y + Mark.Y, MarkPuffAcross * Fade, FTint.Glow,
      MarkPuffLevel * Fade);
  end;
end;

function LayerOf(const AOrb: TOrb): TOrbLayer;
begin
  Result := olInFront;
  if AOrb.FDepth < 0 then
    Result := olBehind;
end;

procedure TOrbFlock.DrawLayer(const ACanvas: TDynamicCanvas;
  AOrigin: TSdlPoint; AAlpha: Single; ALayer: TOrbLayer);
begin
  if ALayer = olBehind then
    DrawMarks(ACanvas, AOrigin, AAlpha);
  for var Orb in FOrbs do
    if (Orb.FState <> osGone) and (LayerOf(Orb) = ALayer) then
      DrawOrb(ACanvas, Orb, AOrigin, AAlpha);
  if ALayer = olInFront then
    DrawDust(ACanvas, AOrigin, AAlpha);
end;

procedure TOrbFlock.Draw(const ACanvas: TDynamicCanvas; AOrigin: TSdlPoint;
  AAlpha: Single);
begin
  DrawLayer(ACanvas, AOrigin, AAlpha, olBehind);
  DrawLayer(ACanvas, AOrigin, AAlpha, olInFront);
end;

procedure TOrbFlock.Clear;
begin
  FOrbs.Clear;
  FDust.Clear;
  FMarks.Clear;
end;

end.
