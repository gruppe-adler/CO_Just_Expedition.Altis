/*/////////////////////////////////////////////////
Author: Bernhard
			   
File: fn_activateJammer.sqf
Parameters: _netId - the network ID of the jammer to activate
            _on - boolean indicating whether to activate (true) or deactivate (false)
Return: none

Example:
	[(netId myJammerObj), true] call UTIL_fnc_activateJammer;  // in container's Execute field

*///////////////////////////////////////////////

params ["_netId", "_on"];

private _jammer = crowsew_main_jamMap get _netId;
private _jamObj = _jammer select 0;

["crowsew_sounds_setSoundEnable", [_jamObj, _on]] call CBA_fnc_serverEvent;
["crowsew_main_toggleJammer", [_netId, _on]] call CBA_fnc_serverEvent;
