{
  Game.BossBar - the lives of a boss of the field as the long bar along the
  top of the screen tells them (THullBar, drawn by Hud.HullBar): a row over
  the boss itself was lost in the fight, and a boss is one to a screen.

  It comes down as the hero meets the boss, as the bar of the Ram's hull
  does, and goes up after its death. It shows the row of lives the boss
  fights on: a boss with two of them (DiscRage.Scene) empties the bar and
  fills it anew as its shell comes back; the second goes green, amber, red
  as the first did.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit Game.BossBar;
{$I ..\Moon2D.inc}

interface

uses
  Monsters, Game.HullLives;

type
  TBossBar = class
  private
    FShown: Boolean;
    FTicks, FLastTicks: Integer; // up to all lit; down again past the death
    FDeadTicks: Integer;
    FShare: Single;
    FHitTicks: Integer;
    procedure Observe(const ABoss: TMonster);
    procedure GoUp;
  public
    procedure Clear;
    // Once per logic tick; ABoss - of the hero's screen, nil - none there
    procedure Tick(const ABoss: TMonster);
    function Bar(AAlpha: Single): THullBar;
  end;

// The boss of the screen, dead or alive; nil - none
function BossOn(const AField: TMonsterField; AScreen: Integer): TMonster;

implementation

uses
  System.Math, Monsters.Defs;

const
  // The empty bar stays this long before it goes up
  LingerTicks = 33;

function BossOn(const AField: TMonsterField; AScreen: Integer): TMonster;
begin
  Result := nil;
  for var Monster in AField.Monsters do
    if (Monster.Def.Category = mcBoss) and (Monster.Screen = AScreen) then
      Exit(Monster);
end;

procedure TBossBar.Clear;
begin
  FShown := False;
  FTicks := 0;
  FLastTicks := 0;
  FDeadTicks := 0;
end;

procedure TBossBar.Tick(const ABoss: TMonster);
begin
  if ABoss = nil then
  begin
    Clear;
    Exit;
  end;
  FLastTicks := FTicks;
  if ABoss.Life = mlAlive then
  begin
    FShown := True;
    FTicks := Min(FTicks + 1, HullBarDropTicks + HullBarBootTicks);
    Observe(ABoss);
  end
  else if FShown then
    GoUp;
end;

procedure TBossBar.Observe(const ABoss: TMonster);
begin
  FShare := ABoss.RowShare;
  // What strikes it between its rows takes nothing
  FHitTicks := HullBarHitTicks;
  if ABoss.HitWithin(HullBarHitTicks) and not ABoss.Transforms then
    FHitTicks := ABoss.TicksSinceHit;
end;

procedure TBossBar.GoUp;
begin
  FShare := 0;
  FHitTicks := Min(FHitTicks + 1, HullBarHitTicks);
  Inc(FDeadTicks);
  if FDeadTicks <= LingerTicks then
    Exit;
  if FLastTicks = 0 then
    FShown := False;
  FTicks := Max(Min(FTicks, HullBarDropTicks) - 1, 0);
end;

function TBossBar.Bar(AAlpha: Single): THullBar;
begin
  Result := Default(THullBar);
  if not FShown then
    Exit;
  Result.Shown := True;
  var Clock: Single := FLastTicks + (FTicks - FLastTicks) * AAlpha;
  Result.Drop := EnsureRange(Clock / HullBarDropTicks, 0, 1);
  // Going up it keeps its cells, as it did not coming down
  Result.Lit := HullBarCells;
  if FDeadTicks = 0 then
    Result.Lit := BarLitAt(FTicks);
  Result.Share := FShare;
  Result.HitTicks := FHitTicks;
  Result.Hot := True;
  Result.Steady := True;
end;

end.
