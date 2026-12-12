# Build from the repository root (the server compiles the app's own engine):
#   docker compose -f server/docker-compose.yml up -d --build
FROM swift:6.0-jammy AS build
WORKDIR /src
COPY Touchline/Models Touchline/Models
COPY Touchline/Engine Touchline/Engine
COPY Touchline/Data Touchline/Data
COPY Touchline/Persistence Touchline/Persistence
COPY server/Package.swift server/Package.resolved* server/
WORKDIR /src/server
RUN swift package resolve
COPY server/Sources Sources
COPY server/Tests Tests
RUN swift build -c release --product TouchlineServer

FROM swift:6.0-jammy-slim
RUN useradd --system --create-home --home-dir /app touchline \
    && mkdir -p /data && chown touchline /data
WORKDIR /app
COPY --from=build /src/server/.build/release/TouchlineServer /app/TouchlineServer
# The datapack sits next to the executable, where the game's DataLoader looks.
COPY Touchline/Data/Resources/*.json /app/
COPY server/Public /app/Public
USER touchline
ENV TOUCHLINE_DATA=/data PORT=8080
VOLUME /data
EXPOSE 8080
CMD ["/app/TouchlineServer"]
