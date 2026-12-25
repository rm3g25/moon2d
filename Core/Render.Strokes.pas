{
  Render.Strokes - light and shapes drawn as triangles with a color in
  each corner: turned pictures, glows, soft lines, streaks and lightning.

  What is drawn in a row with one texture and one way of blending goes to
  the card in one call: a scene of thousands of motes takes a dozen of
  them. So the order of drawing is the caller's, and the last of it goes
  out with Flush.

  The textures are the caller's: white pictures that live in their alpha.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Render.Strokes;
{$I ..\Moon2D.inc}

interface

uses
  Sdl2.Core;

type
  // A color in shares of full, past which it is cut
  TInk = record
    R, G, B: Single;
    function Toward(const AOther: TInk; AShare: Double): TInk;
    function Lit(AShare: Double): TInk;
  end;

  // A point of a line and its share of the line's brightness
  TStrokePoint = record
    X, Y: Double;
    Share: Double;
  end;
  TStrokePath = TArray<TStrokePoint>;

  // A corner of a quad and the point of the texture it shows, 0..1
  TStrokeCorner = record
    X, Y: Double;
    U, V: Double;
  end;
  TStrokeQuad = array [0..3] of TStrokeCorner; // round the quad

  // The pictures light is drawn with
  TStrokeArt = record
    Glow: PSdlTexture; // a soft dot
    Line: PSdlTexture; // bright along the middle row
    Streak: PSdlTexture; // the same, growing to its right end
  end;

  TStrokes = class
  private const
    BatchSize = 6144; // corners; whole triangles
  private
    FRenderer: PSdlRenderer;
    FArt: TStrokeArt;
    FVertices: array [0..BatchSize - 1] of TSdlVertex;
    FCount: Integer;
    FTexture: PSdlTexture;
    FAdds: Boolean;
    FOriginX, FOriginY: Double;
    procedure Take(ATexture: PSdlTexture; AAdds: Boolean);
    procedure Corner(const ACorner: TStrokeCorner; const AInk: TInk;
      AAlpha: Double);
    procedure Stretch(ATexture: PSdlTexture; const AFrom, ATo: TStrokePoint;
      AHalfWidth: Double; const AInk: TInk; AAlpha: Double);
  public
    constructor Create(ARenderer: PSdlRenderer; const AArt: TStrokeArt);
    // What is drawn next stands so far from its place
    procedure MoveTo(AX, AY: Double);
    // ATexture nil - plain color
    procedure Quad(ATexture: PSdlTexture; AAdds: Boolean;
      const ACorners: TStrokeQuad; const AInk: TInk; AAlpha: Double);
    // About its middle, turned by ATurn radians clockwise
    procedure Picture(ATexture: PSdlTexture; AAdds: Boolean; AX, AY, AWidth,
      AHeight, ATurn: Double; const AInk: TInk; AAlpha: Double);
    procedure Fill(ALeft, ATop, ARight, ABottom: Double; const AInk: TInk;
      AAlpha: Double);
    procedure Glow(AX, AY, ARadius: Double; const AInk: TInk; AAlpha: Double);
    // Brightest at the second point: a spark and the way it came
    procedure Streak(AFromX, AFromY, AToX, AToY, AHalfWidth: Double;
      const AInk: TInk; AAlpha: Double);
    // A line through the points, soft across
    procedure Line(const APath: TStrokePath; AHalfWidth: Double;
      const AInk: TInk; AAlpha: Double);
    procedure Flush;
  end;

function StrokePoint(AX, AY: Double; AShare: Double = 1): TStrokePoint;
function StrokeCorner(AX, AY, AU, AV: Double): TStrokeCorner;

implementation

const
  // Fainter than this it is not worth a triangle
  LeastAlpha = 0.004;

function StrokePoint(AX, AY: Double; AShare: Double): TStrokePoint;
begin
  Result.X := AX;
  Result.Y := AY;
  Result.Share := AShare;
end;

function StrokeCorner(AX, AY, AU, AV: Double): TStrokeCorner;
begin
  Result.X := AX;
  Result.Y := AY;
  Result.U := AU;
  Result.V := AV;
end;

function ChannelOf(AShare: Double): UInt8;
begin
  if AShare <= 0 then
    Exit(0);
  if AShare >= 1 then
    Exit(255);
  Result := Round(AShare * 255);
end;

function TInk.Toward(const AOther: TInk; AShare: Double): TInk;
begin
  Result.R := R + (AOther.R - R) * AShare;
  Result.G := G + (AOther.G - G) * AShare;
  Result.B := B + (AOther.B - B) * AShare;
end;

function TInk.Lit(AShare: Double): TInk;
begin
  Result.R := R * AShare;
  Result.G := G * AShare;
  Result.B := B * AShare;
end;

constructor TStrokes.Create(ARenderer: PSdlRenderer; const AArt: TStrokeArt);
begin
  inherited Create;
  FRenderer := ARenderer;
  FArt := AArt;
end;

procedure TStrokes.MoveTo(AX, AY: Double);
begin
  FOriginX := AX;
  FOriginY := AY;
end;

// With no texture the triangles take the blending of the renderer's own
// drawing, with one - the texture's
procedure TStrokes.Flush;
var
  Before: Integer;
begin
  if FCount = 0 then
    Exit;
  var Blending: Integer := SdlBlendModeBlend;
  if FAdds then
    Blending := SdlBlendModeAdd;
  if FTexture = nil then
  begin
    SDL_SetRenderDrawBlendMode(FRenderer, Blending);
    SDL_RenderGeometry(FRenderer, nil, @FVertices[0], FCount, nil, 0);
  end
  else
  begin
    // The texture may be someone else's too: it gets its own mode back
    SDL_GetTextureBlendMode(FTexture, @Before);
    SDL_SetTextureBlendMode(FTexture, Blending);
    SDL_RenderGeometry(FRenderer, FTexture, @FVertices[0], FCount, nil, 0);
    SDL_SetTextureBlendMode(FTexture, Before);
  end;
  FCount := 0;
end;

// Room for a quad with the given texture and blending
procedure TStrokes.Take(ATexture: PSdlTexture; AAdds: Boolean);
const
  QuadVertices = 6;
begin
  var Same: Boolean := (ATexture = FTexture) and (AAdds = FAdds);
  if Same and (FCount + QuadVertices <= BatchSize) then
    Exit;
  Flush;
  FTexture := ATexture;
  FAdds := AAdds;
end;

procedure TStrokes.Corner(const ACorner: TStrokeCorner; const AInk: TInk;
  AAlpha: Double);
begin
  FVertices[FCount].Position.X := FOriginX + ACorner.X;
  FVertices[FCount].Position.Y := FOriginY + ACorner.Y;
  FVertices[FCount].TexCoord.X := ACorner.U;
  FVertices[FCount].TexCoord.Y := ACorner.V;
  FVertices[FCount].Color.R := ChannelOf(AInk.R);
  FVertices[FCount].Color.G := ChannelOf(AInk.G);
  FVertices[FCount].Color.B := ChannelOf(AInk.B);
  FVertices[FCount].Color.A := ChannelOf(AAlpha);
  Inc(FCount);
end;

procedure TStrokes.Quad(ATexture: PSdlTexture; AAdds: Boolean;
  const ACorners: TStrokeQuad; const AInk: TInk; AAlpha: Double);
const
  TwoTriangles: array [0..5] of Integer = (0, 1, 2, 0, 2, 3);
begin
  if AAlpha < LeastAlpha then
    Exit;
  Take(ATexture, AAdds);
  for var i := 0 to High(TwoTriangles) do
    Corner(ACorners[TwoTriangles[i]], AInk, AAlpha);
end;

procedure TStrokes.Picture(ATexture: PSdlTexture; AAdds: Boolean; AX, AY,
  AWidth, AHeight, ATurn: Double; const AInk: TInk; AAlpha: Double);
var
  Corners: TStrokeQuad;
begin
  var AcrossX: Double := Cos(ATurn) * AWidth / 2;
  var AcrossY: Double := Sin(ATurn) * AWidth / 2;
  var DownX: Double := -Sin(ATurn) * AHeight / 2;
  var DownY: Double := Cos(ATurn) * AHeight / 2;
  Corners[0] := StrokeCorner(AX - AcrossX - DownX, AY - AcrossY - DownY, 0, 0);
  Corners[1] := StrokeCorner(AX + AcrossX - DownX, AY + AcrossY - DownY, 1, 0);
  Corners[2] := StrokeCorner(AX + AcrossX + DownX, AY + AcrossY + DownY, 1, 1);
  Corners[3] := StrokeCorner(AX - AcrossX + DownX, AY - AcrossY + DownY, 0, 1);
  Quad(ATexture, AAdds, Corners, AInk, AAlpha);
end;

procedure TStrokes.Fill(ALeft, ATop, ARight, ABottom: Double;
  const AInk: TInk; AAlpha: Double);
var
  Corners: TStrokeQuad;
begin
  Corners[0] := StrokeCorner(ALeft, ATop, 0, 0);
  Corners[1] := StrokeCorner(ARight, ATop, 0, 0);
  Corners[2] := StrokeCorner(ARight, ABottom, 0, 0);
  Corners[3] := StrokeCorner(ALeft, ABottom, 0, 0);
  Quad(nil, False, Corners, AInk, AAlpha);
end;

procedure TStrokes.Glow(AX, AY, ARadius: Double; const AInk: TInk;
  AAlpha: Double);
begin
  Picture(FArt.Glow, True, AX, AY, ARadius * 2, ARadius * 2, 0, AInk, AAlpha);
end;

// The texture runs along the way from one point to the other
procedure TStrokes.Stretch(ATexture: PSdlTexture; const AFrom,
  ATo: TStrokePoint; AHalfWidth: Double; const AInk: TInk; AAlpha: Double);
const
  Shortest = 1E-6;
begin
  var FromAlpha: Double := AAlpha * AFrom.Share;
  var ToAlpha: Double := AAlpha * ATo.Share;
  if (FromAlpha < LeastAlpha) and (ToAlpha < LeastAlpha) then
    Exit;
  var Way: Double := Sqrt(Sqr(ATo.X - AFrom.X) + Sqr(ATo.Y - AFrom.Y));
  if Way < Shortest then
    Exit;
  var SideX: Double := -(ATo.Y - AFrom.Y) / Way * AHalfWidth;
  var SideY: Double := (ATo.X - AFrom.X) / Way * AHalfWidth;

  Take(ATexture, True);
  Corner(StrokeCorner(AFrom.X + SideX, AFrom.Y + SideY, 0, 0), AInk, FromAlpha);
  Corner(StrokeCorner(ATo.X + SideX, ATo.Y + SideY, 1, 0), AInk, ToAlpha);
  Corner(StrokeCorner(ATo.X - SideX, ATo.Y - SideY, 1, 1), AInk, ToAlpha);
  Corner(StrokeCorner(AFrom.X + SideX, AFrom.Y + SideY, 0, 0), AInk, FromAlpha);
  Corner(StrokeCorner(ATo.X - SideX, ATo.Y - SideY, 1, 1), AInk, ToAlpha);
  Corner(StrokeCorner(AFrom.X - SideX, AFrom.Y - SideY, 0, 1), AInk, FromAlpha);
end;

procedure TStrokes.Streak(AFromX, AFromY, AToX, AToY, AHalfWidth: Double;
  const AInk: TInk; AAlpha: Double);
begin
  Stretch(FArt.Streak, StrokePoint(AFromX, AFromY), StrokePoint(AToX, AToY),
    AHalfWidth, AInk, AAlpha);
end;

procedure TStrokes.Line(const APath: TStrokePath; AHalfWidth: Double;
  const AInk: TInk; AAlpha: Double);
begin
  for var i := 1 to High(APath) do
    Stretch(FArt.Line, APath[i - 1], APath[i], AHalfWidth, AInk, AAlpha);
end;

end.
