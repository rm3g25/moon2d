{
  Pads.Swing - a pad struck by a great blast: thrown away from its heart
  at once, it swings about its place as on a spring till it has died down,
  leaning the way it goes. The blast is as strong all over the screen: where
  the pad is gives the way and not the width.

  It says how far off its place the pad is and how it leans; the pad moves
  itself and all that rides it (Pads.World).

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Pads.Swing;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core;

type
  TPadSwing = record
  private
    FSwings: Boolean;
    FClock: Integer; // ticks since the blow
    FAwayX, FAwayY: Double; // from the heart, a unit long
    function ThrownAt(ATicks: Double): Double;
  public
    procedure Rewind;
    // APad - its middle. A new blast takes over from the one before
    procedure Start(const AHeart, APad: TSdlFPoint);
    // Once per logic tick
    procedure Tick;
    // Off its place at this tick, units
    procedure Offset(out AX, AY: Double);
    // Degrees clockwise, AAlpha of the way from the last tick to this one
    function LeanAt(AAlpha: Single): Double;
    // From the blast on till it hangs still
    property Swings: Boolean read FSwings;
  end;

implementation

const
  SwingTicksPerSecond = 33; // tickRate of Game.Config
  Strength = 11; // units; the first throw goes some nine of them
  Pitch = 7.5; // radians a second: a swing and back takes 0.84 s
  Fade = 0.9; // a second
  StillSeconds = 5;
  // The last of it is eased to nothing over this long
  SettleSeconds = 1;
  LeanPerUnit = 0.022; // radians

procedure TPadSwing.Rewind;
begin
  FSwings := False;
end;

procedure TPadSwing.Start(const AHeart, APad: TSdlFPoint);
const
  Nearest = 1; // on the heart itself there is no way to be thrown
begin
  FSwings := True;
  FClock := 0;
  var WayX: Double := APad.X - AHeart.X;
  var WayY: Double := APad.Y - AHeart.Y;
  var Way: Double := Sqrt(WayX * WayX + WayY * WayY);
  FAwayX := 0;
  FAwayY := 1;
  if Way < Nearest then
    Exit;
  FAwayX := WayX / Way;
  FAwayY := WayY / Way;
end;

procedure TPadSwing.Tick;
begin
  if not FSwings then
    Exit;
  Inc(FClock);
  FSwings := FClock < StillSeconds * SwingTicksPerSecond;
end;

function TPadSwing.ThrownAt(ATicks: Double): Double;
begin
  Result := 0;
  if not FSwings or (ATicks <= 0) then
    Exit;
  var Time: Double := ATicks / SwingTicksPerSecond;
  Result := Strength * Exp(-Fade * Time) * Sin(Pitch * Time);
  var Left: Double := (StillSeconds - Time) / SettleSeconds;
  if Left < 1 then
    Result := Result * Left;
end;

procedure TPadSwing.Offset(out AX, AY: Double);
begin
  var Thrown: Double := ThrownAt(FClock);
  AX := FAwayX * Thrown;
  AY := FAwayY * Thrown;
end;

function TPadSwing.LeanAt(AAlpha: Single): Double;
begin
  Result := FAwayX * ThrownAt(FClock - 1 + AAlpha) * LeanPerUnit * 180 / Pi;
end;

end.
