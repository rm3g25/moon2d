{
  DiscDeath.Fire - a ball of fire and its smoke in the great scenes of
  TEK-R1: puffs thrown out of a point and stopped by the air, white, then
  the color of the fire, then smoke. A function of the seconds since it
  went off and of its number: nothing is kept between two frames.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Fire;
{$I ..\..\Moon2D.inc}

interface

uses
  Sdl2.Core, Render.Strokes;

const
  PuffShapes = 4;

type
  TPuffPictures = array [0..PuffShapes - 1] of PSdlTexture;

  // Two puffs in three burn in Cool, the third in Warm
  TFireInks = record
    First: TInk;
    Cool, Warm: TInk;
    Smoke: TInk;
  end;

  TFireCloud = record
    X, Y: Double;
    Since: Double; // seconds
    Puffs: Integer;
    Scale: Double;
    Number: Integer; // its shape comes from it
    Inks: TFireInks;
  end;

procedure DrawFireCloud(AStrokes: TStrokes; const ASmoke, AFire: TPuffPictures;
  const ACloud: TFireCloud);

implementation

uses
  System.Math, Render.Brush, DiscDeath.Space;

type
  // One puff at one moment
  TPuff = record
    X, Y, Side, Turn: Double;
    Share: Double; // of its life gone
    Hot, Cold: Double; // 0..1
    Warm: Boolean;
  end;

// Thrown out of a point and stopped by the air, then rising
function TryPuff(const ACloud: TFireCloud; AIndex: Integer;
  out APuff: TPuff): Boolean;
begin
  var Dice: TXorShift := DiceOf(AIndex * 97 + ACloud.Number);
  var Angle: Double := Between(Dice, 0, FullTurn);
  var Thrown: Double := Sqrt(Dice.NextUnit);
  var Speed: Double := (22 + 128 * Thrown) * ACloud.Scale;
  var Age: Double := ACloud.Since - Between(Dice, 0, 0.05) * ACloud.Scale;
  var Life: Double := 0.55 + 1.75 * Dice.NextUnit * (1.1 - Thrown * 0.5);
  if ACloud.Scale < 1 then
    Life := Life * 0.55;
  APuff.Share := Age / Life;
  Result := (APuff.Share > 0) and (APuff.Share < 1);
  if not Result then
    Exit;

  var Way: Double := 1 - Exp(-5.2 * Age);
  var Ragged: Double := 1 + 0.35 * Sin(Angle * 5 + ACloud.Number);
  APuff.X := ACloud.X + Cos(Angle) * Speed * Way * Ragged;
  APuff.Y := ACloud.Y + Sin(Angle) * Speed * Way * Ragged * 0.86 -
    Sqr(Age) * 9 * ACloud.Scale - Age * 5;
  APuff.Side := Between(Dice, 30, 76) * ACloud.Scale *
    (0.42 + 0.95 * Way + 0.35 * APuff.Share);
  APuff.Hot := Bounded(1 - Age * (2.4 + 3 * Thrown) / (0.62 * Life));
  APuff.Cold := Risen(APuff.Share, 0.2, 0.62);
  APuff.Warm := AIndex mod 3 = 0;
  APuff.Turn := Between(Dice, 0, 6) + Age * Between(Dice, -0.8, 0.8);
end;

// All the smoke, then all the light on it: two calls to the card a shape,
// not two a puff
procedure DrawFireCloud(AStrokes: TStrokes; const ASmoke, AFire: TPuffPictures;
  const ACloud: TFireCloud);
var
  Puff: TPuff;
begin
  for var Lit := 0 to 1 do
    for var i := 0 to ACloud.Puffs - 1 do
    begin
      if not TryPuff(ACloud, i, Puff) then
        Continue;
      var Ink: TInk := ACloud.Inks.Cool;
      if Puff.Warm then
        Ink := ACloud.Inks.Warm;
      Ink := Ink.Toward(ACloud.Inks.First, Puff.Hot).Toward(ACloud.Inks.Smoke, Puff.Cold);
      if Lit = 0 then
        AStrokes.Picture(ASmoke[i mod PuffShapes], False, Puff.X, Puff.Y, Puff.Side,
          Puff.Side, Puff.Turn, Ink.Lit(1.15), 0.74 * Power(1 - Puff.Share, 0.75))
      else
        AStrokes.Picture(AFire[i mod PuffShapes], True, Puff.X, Puff.Y,
          Puff.Side * 0.92, Puff.Side * 0.92, -Puff.Turn, Ink,
          Mixed(0.42, 0.2, Puff.Hot) * (1 - Puff.Share) * (1 - Puff.Cold));
    end;
end;

end.
