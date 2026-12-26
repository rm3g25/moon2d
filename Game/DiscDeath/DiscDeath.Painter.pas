{
  DiscDeath.Painter - the picture of TEK-R1's death (DiscDeath.Scene), over
  the bent and darkened world: the well behind the disc, the storm about
  it, the iron, the blast, the eye. And the frame of the blow, which stands
  in the world's place: black shapes on white, no light and no half-tones.

  It brings the pictures together - the disc's own layers and those the
  scene needs besides, all in the set boss1-disc - and says what lies over
  what. The caller moves the world on: the frame's shake comes with every
  draw.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Painter;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core, Render.Strokes, DiscDeath.Scene, DiscDeath.Rings, DiscDeath.Storm,
  DiscDeath.Fire, DiscDeath.Blast;

type
  TDiscDeathArt = record
    Skin: TDiscSkin;
    Light: TStrokeArt;
    Smoke, Fire: TPuffPictures;
  end;

  // What stands in the frame of the blow
  TBlowStage = record
    Boxes: TArray<TSdlFRect>; // the walls and the pads
    Hero: PSdlTexture; // the mask of his frame; nil - he is not there
    HeroPlace: TSdlFRect;
    HeroMirrored: Boolean;
  end;

  // A bullet on its way: where it was a tick ago and where it is
  TShotTrace = record
    From, Till: TSdlFPoint;
    Hostile: Boolean;
  end;

  TDiscDeathPainter = class
  private
    FScene: TDiscScene;
    FArt: TDiscDeathArt;
    FStrokes: TStrokes;
    FIron: TDiscIron;
    FStorm: TDiscStorm;
    FBlast: TDiscBlast;
    procedure DrawWell(const AState: TDiscState);
    procedure DrawShots(const AShots: TArray<TShotTrace>; AAlpha: Single);
  public
    // The textures and AScene must outlive it
    constructor Create(ARenderer: PSdlRenderer; AScene: TDiscScene;
      const AArt: TDiscDeathArt);
    destructor Destroy; override;
    // As the scene starts: ASpots - where the lightning may strike, the
    // nearer the heart the earlier
    procedure Prepare(const ASpots: TStrikeSpots; ASeed: Cardinal);
    procedure Draw(const AShake: TSdlPoint; const AShots: TArray<TShotTrace>;
      AAlpha: Single);
    // The frame of the blow is due: the world is not drawn, the two halves
    // of the blow are - what stands, which may be bent, and what is torn
    function BlowShows(AAlpha: Single): Boolean;
    procedure DrawBlowStage(const AStage: TBlowStage);
    procedure DrawBlowTears;
  end;

implementation

uses
  System.Math, Game.Space, DiscDeath.Space;

const
  Darkest: TInk = (R: 0; G: 0; B: 0.02);
  Ink: TInk = (R: 0.02; G: 0.04; B: 0.08); // of the shapes in the blow
  Paper: TInk = (R: 0.93; G: 0.98; B: 1);

constructor TDiscDeathPainter.Create(ARenderer: PSdlRenderer; AScene: TDiscScene;
  const AArt: TDiscDeathArt);
begin
  inherited Create;
  FScene := AScene;
  FArt := AArt;
  FStrokes := TStrokes.Create(ARenderer, AArt.Light);
  FIron := TDiscIron.Create(FStrokes, AArt.Skin);
  FStorm := TDiscStorm.Create(FStrokes, AArt.Smoke);
  FBlast := TDiscBlast.Create(FStrokes, AScene, AArt.Smoke, AArt.Fire, AArt.Light.Glow);
end;

destructor TDiscDeathPainter.Destroy;
begin
  FBlast.Free;
  FStorm.Free;
  FIron.Free;
  FStrokes.Free;
  inherited;
end;

procedure TDiscDeathPainter.Prepare(const ASpots: TStrikeSpots; ASeed: Cardinal);
begin
  FStorm.Gather(FScene.Heart, ASpots, ASeed);
  FBlast.Prime(ASeed xor $5A5A5A5A);
end;

// The light the disc gives, and right behind it a place nothing comes back
// from
procedure TDiscDeathPainter.DrawWell(const AState: TDiscState);
const
  WellSide = 74;
begin
  if AState.Now >= DarkAt then
    Exit;
  var Light: Double := AState.Heat * AState.Size;
  FStrokes.Glow(AState.X, AState.Y, 95, PlasmaBlue, Light * 0.55);
  FStrokes.Glow(AState.X, AState.Y, 40, PlasmaWhite, Light * 0.5);
  var Side: Double := WellSide * AState.Size;
  FStrokes.Picture(FArt.Light.Glow, False, AState.X, AState.Y, Side, Side, 0,
    Darkest, 0.75 * Risen(AState.Now, BendAt, LockAt));
end;

// The vortex has them: long, and bright over the dark
procedure TDiscDeathPainter.DrawShots(const AShots: TArray<TShotTrace>;
  AAlpha: Single);
const
  TailTicks = 1.6;
  HalfWidth = 1.7;
begin
  for var i := 0 to High(AShots) do
  begin
    var StepX: Double := AShots[i].Till.X - AShots[i].From.X;
    var StepY: Double := AShots[i].Till.Y - AShots[i].From.Y;
    var X: Double := AShots[i].From.X + StepX * AAlpha;
    var Y: Double := AShots[i].From.Y + StepY * AAlpha;
    var Glowing: TInk := EmberAmber;
    if AShots[i].Hostile then
      Glowing := PlasmaViolet;
    FStrokes.Streak(X - StepX * TailTicks, Y - StepY * TailTicks, X, Y, HalfWidth,
      Glowing, 1);
    FStrokes.Glow(X, Y, 4, Glowing, 0.8);
  end;
end;

procedure TDiscDeathPainter.Draw(const AShake: TSdlPoint;
  const AShots: TArray<TShotTrace>; AAlpha: Single);
begin
  if not FScene.Running then
    Exit;
  var State: TDiscState := FScene.StateAt(AAlpha);
  FStrokes.MoveTo(AShake.X, AShake.Y);
  if State.Now < BurstAt then
  begin
    DrawWell(State);
    FStorm.DrawBehind(State);
    FIron.DrawDisc(State, FScene.Hero);
    FStorm.DrawBefore(State);
  end;
  DrawShots(AShots, AAlpha);
  FBlast.Draw(State.Now);
  FIron.DrawPlates(FScene.Heart, State.Now - BurstAt);
  FIron.DrawEye(FScene.EyeAt(AAlpha), State.Now - BurstAt);
  FBlast.DrawAfterglow(State.Now);
  FStrokes.Flush;
end;

function TDiscDeathPainter.BlowShows(AAlpha: Single): Boolean;
begin
  if not FScene.Running then
    Exit(False);
  var Since: Double := FScene.Seconds(AAlpha) - BurstAt;
  Result := (Since >= 0) and (Since < BlowFrameSeconds);
end;

// Black rays from about the heart to past the frame's corners
procedure TDiscDeathPainter.DrawBlowTears;
const
  TearCount = 46;
  TearReach = 700;
var
  Corners: TStrokeQuad;
begin
  FStrokes.MoveTo(0, 0);
  for var i := 0 to TearCount - 1 do
  begin
    var Angle: Double := i / TearCount * FullTurn + Chance(i, 7, 7) * 0.12;
    var From: Double := 60 + 120 * Chance(i, 8, 7);
    var Half: Double := 5 * (0.6 + 3.4 * Sqr(Chance(i, 9, 7)));
    var AlongX: Double := Cos(Angle);
    var AlongY: Double := Sin(Angle);
    var TipX: Double := FScene.Heart.X + AlongX * TearReach;
    var TipY: Double := FScene.Heart.Y + AlongY * TearReach;
    Corners[0] := StrokeCorner(FScene.Heart.X + AlongX * From,
      FScene.Heart.Y + AlongY * From, 0, 0);
    Corners[1] := StrokeCorner(TipX - AlongY * Half, TipY + AlongX * Half, 0, 0);
    Corners[2] := StrokeCorner(TipX + AlongY * Half, TipY - AlongX * Half, 0, 0);
    Corners[3] := Corners[0];
    FStrokes.Quad(nil, False, Corners, Ink, 1);
  end;
  FIron.DrawTorn(FScene.Heart, Ink);
  FStrokes.Flush;
end;

procedure TDiscDeathPainter.DrawBlowStage(const AStage: TBlowStage);
begin
  FStrokes.MoveTo(0, 0);
  FStrokes.Fill(0, 0, FrameWidth, FrameHeight, Paper, 1);
  for var i := 0 to High(AStage.Boxes) do
    FStrokes.Fill(AStage.Boxes[i].X, AStage.Boxes[i].Y,
      AStage.Boxes[i].X + AStage.Boxes[i].W, AStage.Boxes[i].Y + AStage.Boxes[i].H,
      Ink, 1);
  if AStage.Hero <> nil then
  begin
    var Width: Double := AStage.HeroPlace.W;
    if AStage.HeroMirrored then
      Width := -Width;
    FStrokes.Picture(AStage.Hero, False, AStage.HeroPlace.X + AStage.HeroPlace.W / 2,
      AStage.HeroPlace.Y + AStage.HeroPlace.H / 2, Width, AStage.HeroPlace.H, 0, Ink, 1);
  end;
  FStrokes.Flush;
end;

end.
