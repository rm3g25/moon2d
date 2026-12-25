{
  Game.Upheaval - the world shaken to its frame about one point: the clock
  of a great death. The world is drawn into the heart, held there a
  breath, falls in with it, stands so in the dark, and is struck: the bend
  lets go, a wave rolls out and an echo after it.

  It says how the frame is bent at any moment (Render.Bend), how dark it
  is, how fast the world is to go - on the crest of the wave time all but stops - and when
  the blow falls. It draws nothing, wounds nobody and does not know what
  dies: the lengths of the stages come with the start.

  The clock is the world's own ticks, so a slowed world slows it too: the
  crest is told in the world's seconds and lasts longer to the eye.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Game.Upheaval;
{$I ..\Moon2D.inc}

interface

uses
  Sdl2.Core, Render.Bend;

const
  UpheavalTicksPerSecond = 33; // tickRate of Game.Config

type
  // The stages before the blow, seconds
  TUpheavalPlan = record
    Gather: Single; // the well deepens
    Hold: Single; // at its full
    Fall: Single; // in on itself
    Dark: Single; // the light gone, the world still drawn in
    function TillBlow: Single;
  end;

  TUpheaval = class
  private
    FRunning: Boolean;
    FBlown: Boolean; // the blow has fallen
    FStruck: Boolean;
    FTicks: Integer;
    FHeart: TSdlFPoint;
    FPlan: TUpheavalPlan;
    function Seconds(AAlpha: Single): Double;
  public
    // AHeart - units of the frame. A new start takes over from the one
    // under way
    procedure Start(const AHeart: TSdlFPoint; const APlan: TUpheavalPlan);
    // Once per logic tick
    procedure Tick;
    procedure Clear;
    // The world's seconds since the blow, AAlpha ticks past the current
    // one; below zero before it and while nothing runs
    function SinceBlow(AAlpha: Single): Double;
    function BendAt(AAlpha: Single): TBend;
    // How far the light is gone from the world, 0..1
    function GloomAt(AAlpha: Single): Single;
    // How fast the world is to go: 1 but on the crest
    function Pace: Double;
    property Running: Boolean read FRunning;
    // The blow fell on this tick
    property Struck: Boolean read FStruck;
  end;

implementation

uses
  System.Math;

const
  // The world's seconds after the blow when time all but stops, and lets go
  CrestFrom = 0.08;
  CrestTill = 0.2164;
  CrestPace = 0.22;

  // The wave: where its crest starts, how far it would ever get, units, and
  // the share of the way left it covers a second
  WaveStart = 4;
  WaveRange = 630;
  WaveHaste = 1.5;
  WaveHeight = 34;
  WaveFade = 1.5;
  WaveWidth = 26;
  EchoDelay = 0.17;
  EchoHeight = 20;
  EchoFade = 1.7;
  EchoWidth = 18;
  // The waves are far past every frame and too low to see
  Settled = 3.0;

  // The blow lets go of what the well had drawn in: over so many of the
  // world's seconds, the most of it on the crest
  LetGoSeconds = 0.2;

  // The light goes with the well, more of it with the fall, and the dark
  // leaves next to none; the blow gives it back over this long, seconds
  GatherGloom = 0.62;
  FallGloom = 0.2;
  DarkGloom = 0.93;
  GloomLifts = 0.05;

  NotStruck = -1;

function Eased(AShare: Double): Double;
begin
  Result := AShare * AShare * (3 - 2 * AShare);
end;

// A stage of no length is over as it begins
function ShareOf(ASeconds, ALength: Double): Double;
begin
  if ALength <= 0 then
    Result := Ord(ASeconds >= 0)
  else
    Result := EnsureRange(ASeconds / ALength, 0.0, 1.0);
end;

function WaveAt(ASeconds, AHeight, AFade, AWidth: Double): TBendWave;
begin
  Result := Default(TBendWave);
  if ASeconds < 0 then
    Exit;
  Result.Reach := WaveStart + WaveRange * (1 - Exp(-WaveHaste * ASeconds));
  Result.Height := AHeight * Exp(-AFade * ASeconds);
  Result.Width := AWidth;
end;

function TUpheavalPlan.TillBlow: Single;
begin
  Result := Gather + Hold + Fall + Dark;
end;

procedure TUpheaval.Start(const AHeart: TSdlFPoint; const APlan: TUpheavalPlan);
begin
  FRunning := True;
  FBlown := False;
  FStruck := False;
  FTicks := 0;
  FHeart := AHeart;
  FPlan := APlan;
end;

procedure TUpheaval.Tick;
begin
  FStruck := False;
  if not FRunning then
    Exit;
  Inc(FTicks);
  var Since := SinceBlow(0);
  FStruck := not FBlown and (Since >= 0);
  FBlown := FBlown or FStruck;
  if Since > Settled then
    Clear;
end;

procedure TUpheaval.Clear;
begin
  FRunning := False;
  FStruck := False;
end;

function TUpheaval.Seconds(AAlpha: Single): Double;
begin
  Result := (FTicks + AAlpha) / UpheavalTicksPerSecond;
end;

function TUpheaval.SinceBlow(AAlpha: Single): Double;
begin
  if FRunning then
    Result := Seconds(AAlpha) - FPlan.TillBlow
  else
    Result := NotStruck;
end;

function TUpheaval.BendAt(AAlpha: Single): TBend;
begin
  Result := Default(TBend);
  if not FRunning then
    Exit;
  Result.Heart := FHeart;

  var Now := Seconds(AAlpha);
  var FallsAt: Double := FPlan.Gather + FPlan.Hold;
  var Since := SinceBlow(AAlpha);
  var Kept: Double := 1 - Eased(ShareOf(Since, LetGoSeconds));
  Result.Well := Kept * Eased(ShareOf(Now, FPlan.Gather));
  Result.Fall := Kept * ShareOf(Now - FallsAt, FPlan.Fall);
  Result.Waves[0] := WaveAt(Since, WaveHeight, WaveFade, WaveWidth);
  Result.Waves[1] := WaveAt(Since - EchoDelay, EchoHeight, EchoFade, EchoWidth);
end;

function TUpheaval.GloomAt(AAlpha: Single): Single;
begin
  if not FRunning then
    Exit(0);
  var Now := Seconds(AAlpha);
  var FallsAt: Double := FPlan.Gather + FPlan.Hold;
  if Now < FallsAt + FPlan.Fall then
    Exit(GatherGloom * Eased(ShareOf(Now, FPlan.Gather)) +
      FallGloom * ShareOf(Now - FallsAt, FPlan.Fall));

  var Since := SinceBlow(AAlpha);
  if Since < 0 then
    Result := DarkGloom
  else
    Result := DarkGloom * (1 - ShareOf(Since, GloomLifts));
end;

function TUpheaval.Pace: Double;
begin
  var Since := SinceBlow(0);
  if (Since >= CrestFrom) and (Since < CrestTill) then
    Result := CrestPace
  else
    Result := 1;
end;

end.
