# Touchline league server

Online leagues for Touchline. A few managers each take a club, the rest of the league is filled with clubs the computer runs, and the server plays a round when everyone has said they are ready (or when the round's deadline passes).

The server is authoritative. Every match is played here by the game's own match engine. `Sources/TouchlineServer/Game` links to the app's `Models`, `Engine`, `Data` and `Persistence` folders, so the server always plays the same football as the app. Phones only send a lineup and tactics, so nobody can edit a result or a squad.

It comes with a small web client in `Public/` that works in any phone browser, so you can play before the iOS app has an online mode.

## What a season looks like

1. **Host creates the league.** They pick a club, a format (home and away, or once each) and a round deadline. They get an invite code.
2. **Friends join.** Each friend opens the site, enters the code and picks a club nobody else has.
3. **Host fills and starts the league.** The host adds computer clubs (up to 24 clubs in total) and starts it. The fixtures are drawn.
4. **Each round, managers set their team.** They choose formation, mentality, pressing, tempo, width, passing, the starting eleven and up to seven substitutes, then tap **Ready**.
5. **The round is played.** That happens when everyone is ready or the deadline passes. The host can also play it early. Players recover over the week between rounds, and injuries and bans carry over.
6. **Everyone can read the results.** Each match has a report: score, stats, the full commentary and player ratings.

## Running it on your server

You need Docker with the compose plugin, and ideally a domain name pointing at the server.

```bash
git clone <your fork> touchline && cd touchline/server
echo "DOMAIN=football.example.com" > .env
docker compose up -d --build
```

Caddy gets and renews an HTTPS certificate for the domain on its own. Ports 80 and 443 must be open. League data lives in the `touchline-data` Docker volume.

- **Update:** `git pull && docker compose up -d --build`
- **Logs:** `docker compose logs -f touchline`
- **Back up:** copy the JSON files out of the volume, for example `docker compose cp touchline:/data ./backup`

If you have no domain yet, `DOMAIN=:80` serves plain HTTP. That is fine for a quick test on a LAN, but don't use it over the internet: manager tokens would travel unencrypted.

### Settings (environment variables)

| Variable | Default | |
|---|---|---|
| `PORT` | `8080` | Port the server listens on (inside the container) |
| `TOUCHLINE_DATA` | `data` (`/data` in Docker) | Folder for league files |
| `MAX_LEAGUES` | `50` | Leagues the server will hold before refusing new ones |

## Security notes

- **Tokens:** a manager is whoever holds their token. The token is created when they create or join a league, and the web client keeps it in the browser's local storage. Lose it and you lose the club, so don't clear site data mid-season.
- **League files:** they hold every manager's token. They are written with mode `0600`. Keep the volume private.
- **Never commit secrets.** Nothing secret belongs in this public repository. `.env` (your domain) is git-ignored.
- **Don't share SSH keys.** Deploying needs no SSH key from anyone else. Run the commands above on the server yourself.

## API

Every request and response is JSON. Calls marked *auth* need the header `Authorization: Bearer <token>`.

| Method | Path | |
|---|---|---|
| GET | `/api/catalog` | Clubs to choose from (`key`, name, league, squad rating) |
| GET | `/api/options` | Formations (with their positions), mentalities and so on |
| POST | `/api/leagues` | Create a league: `{leagueName, managerName, clubKey, legs, roundDeadlineHours}`. Returns `{leagueId, token, inviteCode}` |
| POST | `/api/join` | Join a league: `{inviteCode, managerName, clubKey}`. Returns `{leagueId, token, inviteCode}` |
| GET | `/api/leagues/:id` | Table, fixtures and managers. With a token, also `me` and the invite code |
| POST | `/api/leagues/:id/clubs` | *auth, host* Add computer clubs: `{clubKeys: [...]}` |
| DELETE | `/api/leagues/:id/clubs/:clubId` | *auth, host* Remove a computer club before the start |
| POST | `/api/leagues/:id/start` | *auth, host* Draw the fixtures and start |
| GET | `/api/leagues/:id/squad` | *auth* Your squad, tactics and next fixture |
| PUT | `/api/leagues/:id/tactics` | *auth* Any of `formation, mentality, pressing, tempo, width, passingStyle, startingXI (11 ids), substitutes (≤7), captain, penaltyTaker, freeKickTaker, cornerTaker` |
| POST | `/api/leagues/:id/ready` | *auth* `{ready: true}`. When every manager is ready, the round is played at once |
| POST | `/api/leagues/:id/play` | *auth, host* Play the current round now |
| GET | `/api/leagues/:id/matches/:fixtureId` | The match report |

## Developing

```bash
cd server
cp ../Touchline/Data/Resources/*.json .build/release/   # the datapack, next to the binary
swift build -c release && .build/release/TouchlineServer
swift test
```

This works on macOS with Xcode 16 or later, or on Linux with Swift 6. The game's model code builds on Linux unchanged, and CI runs the server tests there (`.github/workflows/server.yml`).

## Not done yet

- **An online mode in the iOS app.** The app could talk to this API directly (a "Leagues" screen with the same calls as the web client).
- **Transfers and the rest of a career.** Today squads are fixed for the season: there are no transfers, finances, cups or development between rounds.
- **Live matches.** Rounds are played whole on the server. Watching them live would mean storing the minute-by-minute events and replaying them on the phone, which the app's live match screen already knows how to do.
