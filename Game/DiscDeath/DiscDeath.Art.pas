{
  DiscDeath.Art - the pictures of TEK-R1's death (DiscDeath.Painter) by
  their names in the disc's own set: its layers and what
  tools/disc-death/build_set.py has added to them.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Art;
{$I ..\..\Moon2D.inc}

interface

uses
  Monsters.Disc, DiscDeath.Painter;

// The first call loads the pictures, the later ones find them loaded. They
// are AArt's and go with it
function DeathArtOf(AArt: TDiscArt): TDiscDeathArt;

implementation

uses
  System.SysUtils, DiscDeath.Storm;

function DeathArtOf(AArt: TDiscArt): TDiscDeathArt;
begin
  Result.Skin.Rim := AArt.Picture('rim');
  Result.Skin.RimWorn := AArt.Picture('rimDamaged');
  Result.Skin.RimBlur := AArt.Picture('rimBlur');
  Result.Skin.Core := AArt.Picture('core');
  Result.Skin.CoreWorn := AArt.Picture('coreDamaged');
  Result.Skin.Iris := AArt.Picture('iris');
  Result.Light.Glow := AArt.Picture('glow');
  Result.Light.Line := AArt.Picture('line');
  Result.Light.Streak := AArt.Picture('streak');
  for var i := 0 to PuffShapes - 1 do
  begin
    Result.Smoke[i] := AArt.Picture('smoke' + IntToStr(i));
    Result.Fire[i] := AArt.Picture('fire' + IntToStr(i));
  end;
end;

end.
