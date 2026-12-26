/*/////////////////////////////////////////////////
Author: Bernhard
			   
File: fn_playIntro.sqf
Parameters: none
Return: none

Example:
	spawn MOVE_fnc_playIntro;

*///////////////////////////////////////////////

// if (isServer) then {
// 	[getPos target_pier vectorAdd [0, 0, 150], 0] call UTIL_fnc_spawnFlare;
// 	[getPos target_bunker_E vectorAdd [0, 0, 150], 0] call UTIL_fnc_spawnFlare;
// 	[getPos target_bunker_C_E vectorAdd [0, 0, 150], 0] call UTIL_fnc_spawnFlare;
// 	[getPos target_bunker_W vectorAdd [0, 0, 150], 0] call UTIL_fnc_spawnFlare;
// };

if (!hasInterface) exitWith {};

setViewDistance (2000 max viewDistance);

BIS_fnc_establishingShot_fakeUAV = nil;		// workaround for BI bug
[
	aircraft_carrier,  // cam target and rotational center
	"""USS Freedom"" nord-östlich von Altis", // intro text
	65,     // altitude of cam
	140,    // radius of cam rotation
	135,    // 180 means looking from South to North
	0,      // 0 counter clockwise rotation, 1 clockwise rotation
	[
		// ["\A3\ui_f\data\Map\Markers\Military\marker_CA.paa", [0, 1, 0, 1], target_pier, 1, 1, 0, "Pier", 0],
		// ["\A3\ui_f\data\Map\Markers\Military\marker_CA.paa", [0, 1, 0, 1], target_bunker_E, 1, 1, 0, "Bunker East", 0],
		// ["\A3\ui_f\data\Map\Markers\Military\marker_CA.paa", [0, 1, 0, 1], target_bunker_C_E, 1, 1, 0, "Bunker Center", 0],
		// ["\A3\ui_f\data\Map\Markers\Military\marker_CA.paa", [0, 1, 0, 1], target_bunker_W, 1, 1, 0, "Bunker West", 0] 
	],
	0, 
	true, 
	13		// duration of shot
] spawn BIS_fnc_establishingShot;
camUseNVG true;

spawn MOVE_fnc_playIntroHeli;

// get objects to animate
private _carrierParts = aircraft_carrier getVariable ["bis_carrierParts", []];
private _hull4_2 = (_carrierParts select { (_x#0) isKindOf "Land_Carrier_01_hull_04_2_F"})#0#0;
private _hull4_1 = (_carrierParts select { (_x#0) isKindOf "Land_Carrier_01_hull_04_1_F"})#0#0;
private _hull7 = (_carrierParts select { (_x#0) isKindOf "Land_Carrier_01_hull_07_1_F"})#0#0;
private _launchInfos = [
	[_hull4_2, "Deflector_1", intro_sentinel1, "Vanguard-1"],
	[_hull4_1, "Deflector_2", intro_sentinel2, "Vanguard-2"],
	[_hull7, "Deflector_4", intro_sentinel4, "Vanguard-3"]
];

// helper funtion to launch drone
private _fnc_launchDrone = {
	params ["_part", "_animation", "_drone", "_callsign"];

	// turn deflectors up
	[_part, [_animation, _animation+"_hydraulic_1", _animation+"_hydraulic_2", _animation+"_hydraulic_3"], 10] spawn BIS_fnc_carrier01AnimateDeflectors;

	// wait until deflector is up, then launch drone
	waitUntil { (_part animationPhase _animation) >= 9.9 };	
	[_drone] call BIS_fnc_aircraftCatapultLaunch;
	waitUntil { speed _drone > 200 };
	west createVehicleCrew _drone;
	(group _drone) setGroupIdGlobal [_callsign];
	(group _drone) setCombatMode "BLUE";
	sleep 2;
	
	// turn deflectors down
	[_part, [_animation, _animation+"_hydraulic_1", _animation+"_hydraulic_2", _animation+"_hydraulic_3"], 0] spawn BIS_fnc_carrier01AnimateDeflectors;

	// set waypoints after launch
	private _radius = 1337;
	private _altitude = 1337;
	switch (_drone) do
	{
		case intro_sentinel1: { _radius = 2000; _altitude = 5000; };
		case intro_sentinel2: { _radius = 2250; _altitude = 5250; };
		case intro_sentinel4: { _radius = 2500; _altitude = 5500; };
	};
	// 1. climbing waypoint
	"sentinel_climb" setMarkerText "Climb to 5000m";
	"sentinel_climb" setMarkerAlpha 1;
	private _climbPos = getMarkerPos "sentinel_climb";
	_climbPos set [2, _altitude];
	private _waypoint = (group _drone) addWaypoint [_climbPos, -1];
	_waypoint setWaypointType "MOVE";
	_waypoint setWaypointStatements ["(getPos this select 2) > 5000", "deleteMarker 'sentinel_climb'; (group intro_sentinel1) setCombatMode 'RED';"];	// ensure loitering altitude is reached before completing the waypoint
	// 2. loiter waypoint
	_drone flyInHeightASL [_altitude, _altitude, _altitude]; 
	private _loiterWaypoint = (group _drone) addWaypoint [getMarkerPos "sentinel_loiter_center", -1];
	_loiterWaypoint setWaypointType "LOITER";
	_loiterWaypoint setWaypointLoiterType "CIRCLE";
	_loiterWaypoint setWaypointLoiterRadius _radius;
	_loiterWaypoint setWaypointLoiterAltitude _altitude;
};

// helper funtion to play ambient radio sound
private _fnc_playAmbientRadioSound = {
	waitUntil { (_this animationPhase "Deflector_1") >= 1.0 };
	private _in = playSoundUI ["\A3\Dubbing_Radio_F\Sfx\in2c.ogg"];
	waitUntil { soundParams _in isEqualTo [] };
	private _ambient = playSoundUI ["A3\Sounds_F\sfx\radio\ambient_radio14.wss"];
	waitUntil { soundParams _ambient isEqualTo [] };
	private _out = playSoundUI ["\A3\Dubbing_Radio_F\Sfx\out2c.ogg"];
};

// animate backblast deflectors and launch drones
{ 
	if (_forEachIndex == 0) then { _hull4_2 spawn _fnc_playAmbientRadioSound; };	// play ambient radio sound
	sleep 2; 
	_x spawn _fnc_launchDrone; 
} forEach _launchInfos;


// enable video live feed for anti-radiation missiles
{
	// add "Fired" event handler to send HARM_live_feed_event
	_x addEventHandler ["Fired", {
		params ["_unit", "_weapon", "_muzzle", "_mode", "_ammo", "_magazine", "_projectile", "_gunner"];
		diag_log format ["fn_playIntro.sqf Fired_EH: _projectile = '%1', _gunner = '%2', _magazine = '%3'", _projectile, _gunner, _magazine];
		["HARM_live_feed_event", [_projectile, _gunner, _magazine]] call CBA_fnc_globalEvent;     // send video source and target to other machines
		(group _x) setCombatMode 'BLUE';	// prevent firing another missle while live feed is active
	}];
} forEach [intro_sentinel1, intro_sentinel2, intro_sentinel4];
// EH for HARM_live_feed_event
["HARM_live_feed_event", {
	params ["_projectile", "_gunner", "_magazine"];
	["init", _projectile] call EF_fnc_liveFeedMissile;
	_projectile addEventHandler ["Deleted", { ["close", _projectile] call EF_fnc_liveFeedMissile; }];   // terminate live feed when "Deleted"            

	// enable further missiles after previous have hit
	private _drone = vehicle _gunner;
	if ((_drone ammoOnPylon "pylon1") + (_drone ammoOnPylon "pylon2") > 0 ) then {
		(group _drone) setCombatMode 'RED';		// enable next shot if there are still missiles on the pylons
	} else {
		diag_log format ["fn_playIntro.sqf Deleted_EH: Pylons of '%1' are empty; next drone gets firing permission", _drone];
		switch (_drone) do
		{
			case intro_sentinel1: { (group intro_sentinel2) setCombatMode 'RED'; };
			case intro_sentinel2: { (group intro_sentinel4) setCombatMode 'RED'; };
			case intro_sentinel4: { /* ignore */ };
		};
	};
}] call CBA_fnc_addEventHandler;
