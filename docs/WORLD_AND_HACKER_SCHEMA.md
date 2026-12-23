# NIGHTWIRE World and Hacker NPC Episode Schema

This document defines the episode-authored control surface for the dynamic social world. It is data-only. Episodes cannot ship scripts, expressions, or executable code.

## Character and group ownership

The episode declares its starting characters and optional groups. It also defines which mutations are permitted:

```json
{
  "world_management": {
    "player": {
      "character_management": false,
      "group_management": false
    },
    "actors": {
      "maya": {
        "groups": {
          "create": true,
          "update": false,
          "add_member": true,
          "remove_member": false,
          "delete": false
        }
      },
      "eric": {
        "group_management": false
      }
    },
    "characters": {
      "create": true,
      "update": true,
      "remove": true
    },
    "groups": {
      "create": true,
      "update": true,
      "add_member": true,
      "remove_member": true,
      "delete": true
    }
  },
  "groups": [
    {
      "id": "investigation_group",
      "name": "Investigation",
      "conversation_id": "group_investigation",
      "visible_in_messenger": true,
      "members": ["player", "maya", "eric"]
    }
  ]
}
```

All operations are individually permission-gated. The episode can grant character_management or group_management to specific character IDs under world_management.actors, independently of the hacker profile. Missing permissions are denied. The engine stores changes as episode-scoped save overlays. It never edits the installed episode package.

## Hacker NPC profile

A hacker is declared as a normal character and receives a separate NPC profile. The profile's `conversation_id` must point to a conversation declared by the episode. The hacker character must also appear in that conversation's `participants` list so runtime delivery has a valid destination.

```json
{
  "characters": [
    {
      "id": "unknown_hacker",
      "name": "UNKNOWN",
      "contact_visible": false,
      "conversation_id": "hacker_chat"
    }
  ],
  "npc_profiles": [
    {
      "id": "unknown_hacker",
      "role": "hacker",
      "enabled": true,
      "conversation_id": "hacker_chat",
      "abilities": {
        "character_management": true,
        "group_management": true,
        "conversation_access": true,
        "message_replay": true,
        "live_monitoring": true,
        "conversation_search": true,
        "message_recovery": true,
        "contact_intelligence": true,
        "evidence_discovery": true,
        "file_intelligence": true,
        "identity_investigation": true,
        "threat_alerts": true,
        "mission_guidance": true,
        "emergency_intervention": true
      },
      "access": {
        "conversation_ids": ["*"],
        "character_ids": ["*"],
        "file_ids": ["*"],
        "deleted_messages": true
      }
    }
  ],
  "conversations": [
    {
      "id": "hacker_chat",
      "type": "direct",
      "participants": ["player", "unknown_hacker"],
      "messages": [],
      "choice_prompts": []
    }
  ]
}
```

The wildcard `*` means all episode entities of that category, not all entities outside the game. A narrower list can restrict access to selected conversations, characters or files. A missing/empty access list grants no access. For non-hacker characters, `world_management.actors.<character_id>` can grant broad `character_management` / `group_management` booleans or define operation-level `characters` / `groups` maps. Operation-level maps take precedence and let an episode permit Maya to create a group while denying her permission to delete one. Missing permissions are denied.

## Hacker action vocabulary

| Action | Required ability | Purpose |
|---|---|---|
| `hacker.reveal_conversation` | `conversation_access` | Surface an episode conversation to the player |
| `hacker.replay_messages` | `message_replay` | Replay messages from an authorized conversation |
| `hacker.search_conversations` | `conversation_search` | Search an authorized conversation |
| Live conversation request | `live_monitoring` | Read an authorized conversation marked as live |
| Deleted message recovery | `message_recovery` plus `access.deleted_messages` | Include deleted fictional messages |
| `hacker.contact_intelligence` | `contact_intelligence` | Reveal episode-authorized contact details |
| `hacker.discover_evidence` | `evidence_discovery` | Surface configured evidence items |
| `hacker.inspect_files` | `file_intelligence` | Inspect only episode-authorized file catalogue entries |
| `hacker.investigate_identity` | `identity_investigation` | Reveal a character's authored identity-intelligence fields |
| `hacker.notify` | `threat_alerts` | Send an episode-authored warning |
| `hacker.send_message` / `hacker.guide` | `mission_guidance` | Send a message through the episode-defined hacker chat |
| `hacker.intervene` | `emergency_intervention` | Trigger an event already declared by the episode |
| Character mutations | `character_management` | Create, update or remove characters |
| Group mutations | `group_management` | Create, update, manage members or delete groups |

A granted ability does not bypass access scope. Live monitoring requires its separate ability and captures newly committed messages only for the conversations and character scopes granted to that hacker. Captured messages are delivered into the hacker's episode-defined conversation. Deleted-message recovery requires both the ability and the access flag. Emergency intervention can only dispatch an existing episode event. No action can execute episode-supplied code.

## Declarative event example

```json
{
  "id": "unknown_reorganizes_the_group",
  "condition": true,
  "effects": [
    {
      "type": "hacker_action",
      "actor_id": "unknown_hacker",
      "action": {
        "type": "group.create",
        "group": {
          "id": "private_investigation",
          "name": "Private Investigation",
          "members": ["player", "maya", "eric"],
          "visible_in_messenger": true
        }
      }
    },
    {
      "type": "hacker_action",
      "actor_id": "unknown_hacker",
      "action": {
        "type": "group.remove_member",
        "group_id": "private_investigation",
        "character_id": "eric"
      }
    }
  ]
}
```

## Engine guarantees

- Character and group IDs are stable and unique.
- Group members must be the player or an active episode character.
- Removed characters are removed from group membership.
- Removed characters and deleted groups are represented as tombstones in save state.
- Dynamic direct/group conversations resolve through the same messenger renderer as authored conversations.
- The hacker can inspect dynamic conversations only when the episode access scope allows them.
- The UI never mutates authoritative world state directly.
- All hacker surveillance and intelligence are fictional game mechanics operating only on NIGHTWIRE episode data.


## Typing permissions

Typing capabilities are episode-authored under `typing_capabilities`. Each character ID maps either to a boolean (global permission) or to a conversation-ID map of booleans (conversation-scoped permission). Missing entries deny typing. An active `start_typing` effect is still required; capability alone never creates an indicator.

```json
{
  "typing_capabilities": {
    "maya": {
      "maya_chat": true,
      "group_chat": false
    },
    "unknown_hacker": {
      "hacker_chat": true
    }
  }
}
```
