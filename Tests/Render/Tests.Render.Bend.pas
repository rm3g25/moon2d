{
  Tests.Render.Bend - the frame bent about a point, as the stand of the
  disc's death has it: where the well, its fall and the wave make a point
  of the frame look; nothing bends in a still one; the frame's edges stand
  whatever bends it, and no point looks past them. The grid: its corners
  over the whole frame, the picture's place in the texture taken in, every
  index a corner of it.

  How it looks on the window is the card's: a live run (the Q key of the
  debug keyboard).

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Tests.Render.Bend;

interface

uses
  DUnitX.TestFramework,
  Render.Bend;

type
  [TestFixture]
  TBendTests = class
  public
    [Test]
    procedure TestNothingBendsAStillFrame;
    [Test]
    procedure TestTheWellDrawsInAndWindsAsTheStand;
    [Test]
    procedure TestTheFallPullsThePictureInAsTheStand;
    [Test]
    procedure TestTheWavePushesAsTheStand;
    [Test]
    procedure TestTheEdgesStandWhateverBends;
    [Test]
    procedure TestNoPointLooksPastTheFrame;
  end;

  [TestFixture]
  TBendMeshTests = class
  public
    [Test]
    procedure TestTheGridCoversTheFrame;
    [Test]
    procedure TestItLooksWhereTheFrameLiesInItsTexture;
    [Test]
    procedure TestEveryIndexIsACorner;
  end;

implementation

uses
  Sdl2.Core;

const
  FrameWide = 512;
  FrameTall = 384;
  // The stand keeps a hundredth of a unit under its distances
  PointSlack = 0.03;
  Fine = 1e-4;
  // Two corners of the stand's grid, near its heart and far below it
  NearX = 320;
  NearY = 156.44444;
  FarX = 142.22222;
  FarY = 213.33333;

function StandsHeart: TBend;
begin
  Result := Default(TBend);
  Result.Heart.X := 248;
  Result.Heart.Y := 120;
end;

function Shows(const ABend: TBend; AX, AY, AWantX, AWantY: Single): Boolean;
begin
  var Seen := ABend.SeenAt(AX, AY, FrameWide, FrameTall);
  Result := (Abs(Seen.X - AWantX) < PointSlack) and (Abs(Seen.Y - AWantY) < PointSlack);
end;

// All of it at once: the well at its full, half fallen, and a wave
function Wildest: TBend;
begin
  Result := StandsHeart;
  Result.Well := 1;
  Result.Fall := 0.5;
  Result.Waves[0].Reach := 60;
  Result.Waves[0].Height := 34;
  Result.Waves[0].Width := 26;
end;

procedure TBendTests.TestNothingBendsAStillFrame;
begin
  var Bend := StandsHeart;
  Assert.IsTrue(Bend.Still, 'Nothing set');
  Assert.IsTrue(Shows(Bend, NearX, NearY, NearX, NearY), 'A point shows itself');
  Bend.Waves[1].Height := 1;
  Assert.IsFalse(Bend.Still, 'The echo alone bends');
end;

procedure TBendTests.TestTheWellDrawsInAndWindsAsTheStand;
begin
  var Bend := StandsHeart;
  Bend.Well := 0.5;
  Assert.IsTrue(Shows(Bend, NearX, NearY, 304.7496, 172.0506), 'Half deep, near');
  Assert.IsTrue(Shows(Bend, FarX, FarY, 137.8350, 204.5962), 'Half deep, far');
  Bend.Well := 1;
  Assert.IsTrue(Shows(Bend, NearX, NearY, 286.6249, 182.3118), 'At its full, near');
  Assert.IsTrue(Shows(Bend, FarX, FarY, 134.1387, 195.7009), 'At its full, far');
end;

procedure TBendTests.TestTheFallPullsThePictureInAsTheStand;
begin
  var Bend := StandsHeart;
  Bend.Well := 1;
  Bend.Fall := 0.5;
  Assert.IsTrue(Shows(Bend, NearX, NearY, 301.0111, 195.9068), 'Near');
  Assert.IsTrue(Shows(Bend, FarX, FarY, 118.6573, 208.5581), 'Far');
end;

// Three tenths of a second after the blow, the echo behind the wave
procedure TBendTests.TestTheWavePushesAsTheStand;
begin
  var Bend := StandsHeart;
  Bend.Waves[0].Reach := 232.29426;
  Bend.Waves[0].Height := 21.67936;
  Bend.Waves[0].Width := 26;
  Bend.Waves[1].Reach := 115.61417;
  Bend.Waves[1].Height := 16.03428;
  Bend.Waves[1].Width := 18;
  Assert.IsTrue(Shows(Bend, FarX, FarY, 138.8764, 216.2856), 'Behind the wave');
  Assert.IsTrue(Shows(Bend, 426.66667, 284.44444, 434.9663, 292.0834), 'Before it');
end;

procedure TBendTests.TestTheEdgesStandWhateverBends;
begin
  var Bend := Wildest;
  Assert.IsTrue(Shows(Bend, 0, 100, 0, 100), 'The left');
  Assert.IsTrue(Shows(Bend, FrameWide, 100, FrameWide, 100), 'The right');
  Assert.IsTrue(Shows(Bend, 250, 0, 250, 0), 'The top');
  Assert.IsTrue(Shows(Bend, 250, FrameTall, 250, FrameTall), 'The bottom');
end;

procedure TBendTests.TestNoPointLooksPastTheFrame;
begin
  var Bend := Wildest;
  Bend.Heart.X := 20;
  Bend.Heart.Y := 370;
  Bend.Waves[0].Height := 400;
  for var i := 0 to FrameWide div 8 do
    for var j := 0 to FrameTall div 8 do
    begin
      var Seen := Bend.SeenAt(i * 8, j * 8, FrameWide, FrameTall);
      Assert.IsTrue((Seen.X >= 0) and (Seen.X <= FrameWide), 'Across');
      Assert.IsTrue((Seen.Y >= 0) and (Seen.Y <= FrameTall), 'Down');
    end;
end;

function WholeTexture: TSdlFRect;
begin
  Result.X := 0;
  Result.Y := 0;
  Result.W := 1;
  Result.H := 1;
end;

procedure TBendMeshTests.TestTheGridCoversTheFrame;
begin
  var Mesh := TBendMesh.Create(FrameWide, FrameTall);
  try
    Mesh.Place(StandsHeart, WholeTexture);
    var First := Mesh.Vertices[0];
    var Last := Mesh.Vertices[High(Mesh.Vertices)];
    Assert.IsTrue((First.Position.X = 0) and (First.Position.Y = 0), 'From its corner');
    Assert.IsTrue(Abs(Last.Position.X - FrameWide) < Fine, 'To its right');
    Assert.IsTrue(Abs(Last.Position.Y - FrameTall) < Fine, 'To its bottom');
    Assert.IsTrue(Abs(Last.TexCoord.X - 1) < Fine, 'Still, it shows its own place');
  finally
    Mesh.Free;
  end;
end;

procedure TBendMeshTests.TestItLooksWhereTheFrameLiesInItsTexture;
begin
  var Sheet: TSdlFRect;
  Sheet.X := 0.1;
  Sheet.Y := 0.2;
  Sheet.W := 0.5;
  Sheet.H := 0.25;
  var Mesh := TBendMesh.Create(FrameWide, FrameTall);
  try
    Mesh.Place(StandsHeart, Sheet);
    var First := Mesh.Vertices[0];
    var Last := Mesh.Vertices[High(Mesh.Vertices)];
    Assert.IsTrue(Abs(First.TexCoord.X - 0.1) < Fine, 'Its left');
    Assert.IsTrue(Abs(First.TexCoord.Y - 0.2) < Fine, 'Its top');
    Assert.IsTrue(Abs(Last.TexCoord.X - 0.6) < Fine, 'Its right');
    Assert.IsTrue(Abs(Last.TexCoord.Y - 0.45) < Fine, 'Its bottom');
  finally
    Mesh.Free;
  end;
end;

procedure TBendMeshTests.TestEveryIndexIsACorner;
begin
  var Mesh := TBendMesh.Create(FrameWide, FrameTall);
  try
    var Highest := 0;
    for var Index in Mesh.Indices do
      if Index > Highest then
        Highest := Index;
    Assert.AreEqual(Integer(High(Mesh.Vertices)), Highest, 'The last corner is used, none past it');
  finally
    Mesh.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TBendTests);
  TDUnitX.RegisterTestFixture(TBendMeshTests);

end.
