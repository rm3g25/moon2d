{
  DiscDeath.Space - the ground rules of the scene TEK-R1 dies in: how its
  shares of time run, how a ring stands in depth and falls onto the flat
  frame, and the dice that give one answer to one question - a flicker
  drawn twice in a tick is the same flicker.

  Moon 2D remake. Requires Delphi 10.3+ (inline var).
}
unit DiscDeath.Space;
{$I ..\..\Moon2D.inc}

interface

uses
  Render.Brush, Render.Strokes;

const
  FullTurn = 2 * Pi;

  // The hub ends and the inner ring begins, the rings part, the armor's
  // rim: units from the axis; the side of the disc's pictures
  HubRadius = 5.75;
  SplitRadius = 8.62;
  RimRadius = 15.4;
  DiscSide = 36;

  PlasmaBlue: TInk = (R: 0.3; G: 0.72; B: 1);
  PlasmaWhite: TInk = (R: 0.86; G: 0.96; B: 1);
  PlasmaViolet: TInk = (R: 0.62; G: 0.38; B: 1);
  EmberAmber: TInk = (R: 1; G: 0.6; B: 0.2);
  LampRed: TInk = (R: 1; G: 0.14; B: 0.08);
  LampCore: TInk = (R: 1; G: 0.8; B: 0.7);
  PureWhite: TInk = (R: 1; G: 1; B: 1);

type
  // How the plane of a ring stands: tilted about the X axis, then headed
  // about the eye's; radians
  TRingPose = record
    Tilt, Head: Double;
  end;

  // From the disc's middle, units; Z goes away from the eye
  TSpacePoint = record
    X, Y, Z: Double;
  end;

  // On the frame, and how many times its size a thing looks there
  TFlatPoint = record
    X, Y: Double;
    Scale: Double;
  end;

function Bounded(AShare: Double): Double; // 0..1
function Mixed(AFrom, ATo, AShare: Double): Double;
// 0 till AFrom, 1 from ATill on, smooth in between
function Risen(ANow, AFrom, ATill: Double): Double;
// Fast at first, at rest at 1; AShare 0..1
function Settling(AShare: Double): Double;
// 0..1, the same for the same three numbers
function Chance(AWhich, AWhen, AWhat: Integer): Double;
function DiceOf(ANumber: Integer): TXorShift;
function Between(var ADice: TXorShift; AFrom, ATo: Double): Double;

// The point of a ring at AAngle, AOver units off its plane
function OnRing(ARadius, AAngle: Double; const APose: TRingPose;
  AOver: Double = 0): TSpacePoint;
// As the eye sees it, the middle of the disc at AX, AY of the frame
function Flattened(AX, AY: Double; const APoint: TSpacePoint): TFlatPoint;

implementation

const
  // How far the eye is from the frame, units; what comes nearer than this
  // to it grows no more
  EyeDistance = 230;
  NearestToEye = 40;

function Bounded(AShare: Double): Double;
begin
  Result := AShare;
  if Result < 0 then
    Result := 0;
  if Result > 1 then
    Result := 1;
end;

function Mixed(AFrom, ATo, AShare: Double): Double;
begin
  Result := AFrom + (ATo - AFrom) * AShare;
end;

function Risen(ANow, AFrom, ATill: Double): Double;
begin
  var Share: Double := Bounded((ANow - AFrom) / (ATill - AFrom));
  Result := Share * Share * (3 - 2 * Share);
end;

function Settling(AShare: Double): Double;
begin
  Result := 1 - (1 - AShare) * (1 - AShare) * (1 - AShare);
end;

// Multiplied in 64 bits and cut to 32: the overflow checks stay quiet
function Scattered(AValue, AFactor: Cardinal): Cardinal;
begin
  Result := Cardinal((UInt64(AValue) * AFactor) and $FFFFFFFF);
end;

function Mingled(AWhich, AWhen, AWhat: Integer): Cardinal;
begin
  Result := Scattered(Cardinal(AWhich and $FFFFFF) + 7, 374761393) xor
    Scattered(Cardinal(AWhen and $FFFFFF) + 3, 668265263) xor
    Scattered(Cardinal(AWhat and $FFFFFF) + 11, 2246822519);
  Result := Scattered(Result xor (Result shr 13), 1274126177);
  Result := Scattered(Result xor (Result shr 16), 3266489917);
  Result := Result xor (Result shr 15);
end;

function Chance(AWhich, AWhen, AWhat: Integer): Double;
begin
  Result := (Mingled(AWhich, AWhen, AWhat) and $FFFFFF) / $1000000;
end;

// Zero would stay zero for good
function DiceOf(ANumber: Integer): TXorShift;
begin
  Result.Seed := Mingled(ANumber, 0, 0) or 1;
end;

function Between(var ADice: TXorShift; AFrom, ATo: Double): Double;
begin
  Result := AFrom + (ATo - AFrom) * ADice.NextUnit;
end;

function OnRing(ARadius, AAngle: Double; const APose: TRingPose;
  AOver: Double): TSpacePoint;
begin
  var InPlaneX: Double := ARadius * Cos(AAngle);
  var InPlaneY: Double := ARadius * Sin(AAngle);
  var TiltedY: Double := InPlaneY * Cos(APose.Tilt) - AOver * Sin(APose.Tilt);
  Result.X := InPlaneX * Cos(APose.Head) - TiltedY * Sin(APose.Head);
  Result.Y := InPlaneX * Sin(APose.Head) + TiltedY * Cos(APose.Head);
  Result.Z := InPlaneY * Sin(APose.Tilt) + AOver * Cos(APose.Tilt);
end;

function Flattened(AX, AY: Double; const APoint: TSpacePoint): TFlatPoint;
begin
  var Away: Double := EyeDistance + APoint.Z;
  if Away < NearestToEye then
    Away := NearestToEye;
  Result.Scale := EyeDistance / Away;
  Result.X := AX + APoint.X * Result.Scale;
  Result.Y := AY + APoint.Y * Result.Scale;
end;

end.
