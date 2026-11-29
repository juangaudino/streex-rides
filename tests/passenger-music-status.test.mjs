import { describe, expect, test } from "bun:test";
import {
  getSpotifyPrimaryStatusMessageKey,
  getSpotifySearchStatusMessageKey,
} from "../src/features/passenger/spotify-status.ts";

describe("Passenger Spotify status copy", () => {
  test("keeps disabled, driver setup and missing Spotify connection distinct", () => {
    expect(getSpotifyPrimaryStatusMessageKey("disabled")).toBe("musicUnavailableDescription");
    expect(getSpotifyPrimaryStatusMessageKey("driver-setup-required")).toBe("spotifyDriverSetup");
    expect(getSpotifyPrimaryStatusMessageKey("not-connected")).toBe("spotifyNotConnected");
  });

  test("explains why search results cannot play when Spotify has no active device", () => {
    expect(getSpotifySearchStatusMessageKey("ready", false)).toBe("spotifyNoDevice");
    expect(getSpotifySearchStatusMessageKey("ready", true)).toBeNull();
    expect(getSpotifySearchStatusMessageKey("not-connected", undefined)).toBeNull();
  });

  test("does not invent an error message for an active playback state", () => {
    expect(getSpotifyPrimaryStatusMessageKey("ready")).toBeNull();
    expect(getSpotifyPrimaryStatusMessageKey(undefined)).toBeNull();
  });
});
