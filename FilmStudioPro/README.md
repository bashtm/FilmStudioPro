# FilmStudioPro 

A decentralized film production management platform on Stacks blockchain for coordinating movie productions, managing crew teams, and tracking scene completion with transparent governance.

## Overview

FilmStudioPro enables studio executives to greenlight films while crew members collaborate on scene production and earn payments. Blockchain technology ensures transparent budget allocation, fair payment distribution, and democratic film reviews.

## Key Features

- **Multi-Film Production**: Manage multiple films simultaneously
- **Crew Governance**: Democratic review system for film releases
- **Scene Tracking**: Schedule and compensate individual scenes
- **Credit System**: Reputation-based crew ranking
- **Budget Management**: Transparent funding and allocation
- **Milestone Payments**: Automatic compensation upon scene completion

## Film Production Phases

- **Preproduction** (0): Planning and script development
- **Production** (1): Active filming phase
- **Postproduction** (2): Editing and review period
- **Released** (3): Successfully completed
- **Shelved** (4): Cancelled by executive

## Smart Contract Functions

### Executive Functions
- `hire-crew`: Register crew members
- `greenlight-film`: Approve new film production
- `lock-studio/unlock-studio`: Emergency controls

### Director Functions
- `update-production-status`: Move film through phases
- `schedule-scene`: Add scenes to production

### Crew Functions
- `wrap-scene`: Complete assigned scenes
- `review-film`: Vote on postproduction quality
- `collect-payment`: Withdraw earned fees

### Financial
- `fund-studio`: Deposit production budget
- `emergency-close-production`: Executive emergency withdrawal

## Credit System

Crew earn credits through:
- **Wrapping Scenes**: +10 credits per scene
- **Reviewing Films**: +10 credits per review

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Executive-only action |
| u101 | Resource not found |
| u102 | Unauthorized access |
| u103 | Invalid input |
| u104 | Insufficient budget |
| u105 | Already exists |
| u106 | Invalid production transition |
| u107 | Film not in production |
| u108 | Scene already filmed |
| u109 | Insufficient reviews |
| u110 | Studio locked |

## Use Cases

1. **Independent Films**: Crowdfund indie productions
2. **Documentary Projects**: Track field production
3. **Short Films**: Manage student productions
4. **Web Series**: Coordinate episodic content
5. **Music Videos**: Schedule creative shoots

