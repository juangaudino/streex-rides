export type SpotifyStatusMessageKey =
  | "musicUnavailableDescription"
  | "spotifyDriverSetup"
  | "spotifyNotConnected"
  | "spotifyNoDevice";

export function getSpotifyPrimaryStatusMessageKey(
  state: string | undefined,
): SpotifyStatusMessageKey | null {
  switch (state) {
    case "disabled":
      return "musicUnavailableDescription";
    case "driver-setup-required":
      return "spotifyDriverSetup";
    case "not-connected":
      return "spotifyNotConnected";
    default:
      return null;
  }
}

export function getSpotifySearchStatusMessageKey(
  state: string | undefined,
  hasActiveDevice: boolean | undefined,
): SpotifyStatusMessageKey | null {
  return state === "ready" && hasActiveDevice === false ? "spotifyNoDevice" : null;
}
