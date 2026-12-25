{
  Effects.Footing - what lies on something that moves: how far the deck
  under it has gone this tick, and how far off its place the deck is drawn
  as it bobs, sags and rocks. The answers come from the game as two
  references, so what falls on a pad rides it and knows no pad.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Effects.Footing;
{$I ..\Moon2D.inc}

interface

uses
  Sdl2.Core;

type
  // The way of this tick, units, of the deck that was under AX, AFeetY a
  // tick ago; nothing for a floor that stands
  TDeckCarry = reference to function(AX, AFeetY: Single): TSdlFPoint;
  // How far below its place the deck under AX, AFeetY is drawn at AX
  TDeckSway = reference to function(AX, AFeetY, AAlpha: Single): Single;

  TFooting = record
    Carry: TDeckCarry;
    Sway: TDeckSway;
  end;

implementation

end.
