/*/////////////////////////////////////////////////
Author: Bernhard
			   
File: fn_setLccAnimations.sqf
Parameters: _lcc - the landing craft
Return: none

Example:
	lcc1 call MOVE_fnc_setLccAnimations;

*///////////////////////////////////////////////

params ["_lcc"];

// Rampe vorne auf, sobald nur noch 2.5m Wasser unter Kiel und Geschwindigkeit < 10 km/h (und Ladedeck unten)
[
	{(getPosATL _this)#2 < 2.5  &&  (speed _this) <10  &&  (_this animationSourcePhase "hull_source") <= 0.1}, 
	{ _this animateDoor  ["ramp_front_source", 1]; }, 
	_lcc
] call CBA_fnc_waitUntilAndExecute;


// Fzg ausladen wenn vordere Rampe unten
[
	{(_this doorPhase "ramp_front_source") >= 1}, 
	{ _this setVehicleCargo objNull; }, 
	_lcc
] call CBA_fnc_waitUntilAndExecute;


// Rampe schließen wenn alle Fzg ausgeladen wurden
[
	{(getVehicleCargo _this) isEqualTo []}, 
	{ _this animateDoor  ["ramp_front_source", 0]; }, 
	_lcc
] call CBA_fnc_waitUntilAndExecute;


// LCC rückwärts Marsch, wenn LCC leer ist und Rampe wieder oben
[
	{(getVehicleCargo _this) isEqualTo []  &&  (_this doorPhase "ramp_front_source") <= 0}, 
	{ 
		[
			{
				params ["_args", "_handle"];
				_args params ["_lcc", "_initPos"];
				private _dist = (_lcc distance2D _initPos) max 0.1;
				private _vel = (-0.8 * _dist) max -6;
				_lcc setVelocityModelSpace [0,_vel,0];
				systemChat format ["_dist %1, _vel %2", _dist, _vel];
					
				if (_dist > 100) then {
					_lcc addTorque [0,0,-400000];

					private _dirDiff = vectorMagnitude (((getPos _lcc) vectorFromTo _initPos) vectorDiff (vectorDir _lcc));

					if (_dirDiff > 1) then {
						[_handle] call CBA_fnc_removePerFrameHandler;
						(group _lcc) addWaypoint [_lcc modelToWorld [-300, -100, 0], -1];
					};
				};
			}, 
			0.1, 
			[lcc, getPos lcc]
		] call CBA_fnc_addPerFrameHandler;
	}, 
	_lcc
] call CBA_fnc_waitUntilAndExecute;

