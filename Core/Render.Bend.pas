{
  Render.Bend - the frame bent about a point: the whole drawn world put on
  the window as a grid of triangles whose corners show the frame a little
  aside.

  Two things bend it. A well about the heart draws the picture in and
  winds it round, as a mass bends the light that passes it; as the well
  falls in on itself the picture runs in after it. A wave is a ring going
  out from the heart that pushes the picture out before it and draws it
  back behind. The frame's edges stand still, so nothing bare comes in
  from outside.

  TBend is the rule, for one moment; TBendMesh is the grid. Neither
  touches SDL: the texture and the drawing are Render.Target's, what bends
  the frame and when is the caller's. The stand of the disc's death is the
  reference, number for number.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Render.Bend;
{$I ..\Moon2D.inc}

interface

uses
  Sdl2.Core;

const
  // One wave and the echo behind it
  BendWaves = 2;

type
  TBendWave = record
    Reach: Single; // how far from the heart its crest is, units
    Height: Single; // how hard it pushes; none at 0
    Width: Single; // of the ring, units
  end;

  TBend = record
    Heart: TSdlFPoint; // units
    Well: Single; // 0..1
    Fall: Single; // 0..1, how far the well has fallen in on itself
    Waves: array [0..BendWaves - 1] of TBendWave;
    // Nothing bends: the frame may go to the window as it is
    function Still: Boolean;
    // The point of a frame AWidth by AHeight that shows at a point of it
    function SeenAt(AX, AY, AWidth, AHeight: Single): TSdlFPoint;
  private
    procedure Turn(ADistance: Double; out AShare, AAngle: Double);
  end;

  TBendMesh = class
  private
    FWidth, FHeight: Integer;
    FVertices: TArray<TSdlVertex>;
    FIndices: TArray<Integer>;
    procedure LinkCells;
  public
    // The frame in units, the renderer's logical size
    constructor Create(AWidth, AHeight: Integer);
    // ASheet - where the frame lies in its texture, in shares of it
    procedure Place(const ABend: TBend; const ASheet: TSdlFRect);
    // The color of the picture till the next Place, which shows it as it is
    procedure Tint(const AColor: TSdlColor);
    property Vertices: TArray<TSdlVertex> read FVertices;
    property Indices: TArray<Integer> read FIndices;
  end;

implementation

uses
  System.Math;

const
  // Cells of 7 units: a wave's ring is some four cells across
  MeshColumns = 72;
  MeshRows = 54;

  // How strong the well is near its heart, and how fast it weakens
  WellMass = 620;
  WellCore = 260; // units squared: keeps the heart itself finite
  WellMostShare = 0.9;
  // The winding, radians: tight about the heart, and a slack one far out
  WindNear = 1.15;
  WindNearReach = 78;
  WindFar = 0.3;
  WindFarReach = 120;
  // The fall eases the well a little and pulls the picture in from here
  FallEase = 0.2;
  FallPull = 0.9;
  FallReach = 120;
  // A wave's push at a unit of height, and what keeps it finite about the
  // heart, units
  WavePush = 1.6;
  WaveCore = 14;
  // The frame is held still at its edge, and free this far in, units
  EdgeHold = 26;

  Untinted: TSdlColor = (R: 255; G: 255; B: 255; A: 255);

function TBend.Still: Boolean;
begin
  Result := (Well <= 0) and (Fall <= 0);
  for var Wave in Waves do
    Result := Result and (Wave.Height <= 0);
end;

// How the arrow from the heart to a point ADistance off is changed: made
// AShare as long and turned by AAngle, radians
procedure TBend.Turn(ADistance: Double; out AShare, AAngle: Double);
begin
  AShare := 1;
  AAngle := 0;
  if Well > 0 then
  begin
    var Depth: Double := Well * (1 - FallEase * Fall);
    AShare := AShare - Depth *
      Min(WellMostShare, WellMass / (Sqr(ADistance) + WellCore));
    AAngle := Depth * (WindNear * Exp(-Sqr(ADistance / WindNearReach)) +
      WindFar * Exp(-ADistance / WindFarReach));
  end;
  if Fall > 0 then
    AShare := AShare + Fall * FallPull * Exp(-ADistance / FallReach);

  for var Wave in Waves do
  begin
    if Wave.Height <= 0 then
      Continue;
    var Across: Double := (ADistance - Wave.Reach) / Wave.Width;
    AShare := AShare + Wave.Height * WavePush * Across * Exp(-Sqr(Across)) /
      (ADistance + WaveCore);
  end;
end;

function HeldIn(AValue, AMost: Double): Double;
begin
  Result := AValue;
  if Result < 0 then
    Result := 0;
  if Result > AMost then
    Result := AMost;
end;

// How far a point may be moved aside, 0..1: not at all on the edge of a
// side ALength long
function FreedomAt(AAt, ALength: Double): Double;
begin
  var FromEdge := AAt;
  if ALength - AAt < FromEdge then
    FromEdge := ALength - AAt;
  Result := HeldIn(FromEdge / EdgeHold, 1);
end;

function TBend.SeenAt(AX, AY, AWidth, AHeight: Single): TSdlFPoint;
var
  Share, Angle: Double;
begin
  var DeltaX: Double := AX - Heart.X;
  var DeltaY: Double := AY - Heart.Y;
  Turn(Sqrt(Sqr(DeltaX) + Sqr(DeltaY)), Share, Angle);
  var SeenX: Double := Heart.X + (DeltaX * Cos(Angle) - DeltaY * Sin(Angle)) * Share;
  var SeenY: Double := Heart.Y + (DeltaX * Sin(Angle) + DeltaY * Cos(Angle)) * Share;

  var Free: Double := FreedomAt(AX, AWidth) * FreedomAt(AY, AHeight);
  Result.X := HeldIn(AX + (SeenX - AX) * Free, AWidth);
  Result.Y := HeldIn(AY + (SeenY - AY) * Free, AHeight);
end;

constructor TBendMesh.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;
  SetLength(FVertices, (MeshColumns + 1) * (MeshRows + 1));
  LinkCells;
end;

// Two triangles a cell; the grid never changes, only where it looks
procedure TBendMesh.LinkCells;
const
  // The corners of a cell: right and down from its first one
  CornerRight: array [0..5] of Integer = (0, 1, 1, 0, 1, 0);
  CornerDown: array [0..5] of Integer = (0, 0, 1, 0, 1, 1);
begin
  SetLength(FIndices, MeshColumns * MeshRows * Length(CornerRight));
  var Next := 0;
  for var i := 0 to MeshColumns * MeshRows - 1 do
    for var j := 0 to High(CornerRight) do
    begin
      var Column := i mod MeshColumns + CornerRight[j];
      var Row := i div MeshColumns + CornerDown[j];
      FIndices[Next] := Row * (MeshColumns + 1) + Column;
      Inc(Next);
    end;
end;

procedure TBendMesh.Tint(const AColor: TSdlColor);
begin
  for var i := 0 to High(FVertices) do
    FVertices[i].Color := AColor;
end;

procedure TBendMesh.Place(const ABend: TBend; const ASheet: TSdlFRect);
begin
  for var i := 0 to High(FVertices) do
  begin
    var Corner: TSdlFPoint;
    Corner.X := i mod (MeshColumns + 1) * FWidth / MeshColumns;
    Corner.Y := i div (MeshColumns + 1) * FHeight / MeshRows;
    var Seen := ABend.SeenAt(Corner.X, Corner.Y, FWidth, FHeight);

    FVertices[i].Position := Corner;
    FVertices[i].Color := Untinted;
    FVertices[i].TexCoord.X := ASheet.X + ASheet.W * Seen.X / FWidth;
    FVertices[i].TexCoord.Y := ASheet.Y + ASheet.H * Seen.Y / FHeight;
  end;
end;

end.
