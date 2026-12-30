#define PLUGIN_VERSION  "2.2"
#define PLUGIN_NAME	"c7m3 sacrifice finale remove ex"

#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <left4dhooks>

public Plugin myinfo =
{
	name = PLUGIN_NAME,
	author = "little_froy",
	description = "game play",
	version = PLUGIN_VERSION,
	url = "https://forums.alliedmods.net/showthread.php?t=350954"
};

bool Valid_map;
bool Done;
bool New_round;

bool is_player_alright(int client)
{
	return !GetEntProp(client, Prop_Send, "m_isIncapacitated");
}

public void OnMapInit(const char[] mapName)
{
    if(strcmp(mapName, "c7m3_port") != 0)
    {
        return;
    }
    Valid_map = true;
    bool set_IsSacrificeFinale = false;
    bool set_trigger_incap_players = false;
    for(int i = 0; i < EntityLump.Length(); i++)
    {
        EntityLumpEntry entry = EntityLump.Get(i);
        if(!set_IsSacrificeFinale)
        {
            int finale_key = entry.FindKey("IsSacrificeFinale");
            if(finale_key != -1)
            {
                set_IsSacrificeFinale = true;
                entry.Update(finale_key, .value = "0");
            }
        }
        if(!set_trigger_incap_players)
        {
            int targetname_key = entry.FindKey("targetname");
            if(targetname_key != -1)
            {
                char targetname[32];
                entry.Get(targetname_key, .valbuf = targetname, .vallen = sizeof(targetname));
                if(strcmp(targetname, "trigger_incap_players") == 0)
                {
                    set_trigger_incap_players = true;
                    EntityLump.Erase(i--);
                }
            }
        }
        delete entry;
        if(set_IsSacrificeFinale && set_trigger_incap_players)
        {
            return;
        }
    }
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if(!Valid_map)
    {
        return;
    }
    if(entity < 1)
    {
        return;
    }
    if(strcmp(classname, "func_button_timed") == 0)
    {
        SDKHook(entity, SDKHook_SpawnPost, OnSpawnPost_func_button_timed);
    }
}

void OnSpawnPost_func_button_timed(int entity)
{
    char name[32];
    GetEntPropString(entity, Prop_Data, "m_iName", name, sizeof(name));
    if(strcmp(name, "generator_button") == 0)
    {
        HookSingleEntityOutput(entity, "OnTimeUp", OnTimeUp);
    }
}

void OnTimeUp(const char[] output, int caller, int activator, float delay)
{
    if(Done)
    {
        return;
    }
    New_round = false;
    Event event = CreateEvent("finale_vehicle_leaving", true);
    if(event)
    {
        event.SetInt("survivorcount", 1);
        event.Fire();
    }
    if(New_round)
    {
        return;
    }
    for(int client = 1; client <= MaxClients; client++)
    {
        if(IsClientInGame(client))
        {
            SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage_client);
            if(GetClientTeam(client) == 2 && IsPlayerAlive(client) && !is_player_alright(client))
            {
                L4D_ReviveSurvivor(client);
            }
            if(New_round)
            {
                return;
            }
        }
    }
    Done = true;
}

public void OnClientPutInServer(int client)
{
    if(Done)
    {
        SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage_client);
    }
}

Action OnTakeDamage_client(int victim, int& attacker, int& inflictor, float& damage, int& damagetype, int& weapon, float damageForce[3], float damagePosition[3], int damagecustom)
{
    if(GetClientTeam(victim) == 2)
    {
        damage = 0.0;
        return Plugin_Handled;
    }
	return Plugin_Continue;
}

public void OnMapEnd()
{
    if(!Valid_map)
    {
        return;
    }
    Valid_map = false;
    reset_all();
}

void reset_all()
{
    New_round = true;
    Done = false;
    for(int client = 1; client <= MaxClients; client++)
    {
        if(IsClientInGame(client))
        {
            SDKUnhook(client, SDKHook_OnTakeDamage, OnTakeDamage_client);
        }
    }
}

void event_round_start(Event event, const char[] name, bool dontBroadcast)
{
    if(!Valid_map)
    {
        return;
    }
    reset_all();
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    if(GetEngineVersion() != Engine_Left4Dead2)
    {
        strcopy(error, err_max, "this plugin only runs in \"Left 4 Dead 2\"");
        return APLRes_SilentFailure;
    }
    return APLRes_Success;
}

public void OnPluginStart()
{
    HookEvent("round_start", event_round_start);

	CreateConVar("c7m3_sacrifice_finale_remove_ex_version", PLUGIN_VERSION, "version of " ... PLUGIN_NAME, FCVAR_NOTIFY | FCVAR_DONTRECORD);
}
