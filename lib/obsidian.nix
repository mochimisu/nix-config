# Shared by the NixOS service and Comet's Home Manager service.
{
  gaiaId = "XQIBVXP-GOKDEV5-SZ2JD43-VQTHAFK-XWEQW6R-JZUP7W3-OPG5OJ3-PCEO5AH";
  folder = {
    id = "obsidian";
    label = "Obsidian";
    ignorePatterns = [
      "(?d).obsidian/workspace.json"
      "(?d).obsidian/workspace-mobile.json"
    ];
    versioning = {
      type = "trashcan";
      params.cleanoutDays = "30";
    };
  };

  # Keep the old registrations paused on the two original peers.
  retiredFolders = {
    wikiskill = {
      id = "wikiskill";
      path = "/home/brandon/stuff/wikiskill";
      paused = true;
    };
    wikiskill-plugin = {
      id = "wikiskill-plugin";
      path = "/home/brandon/plugins/wikiskill";
      paused = true;
    };
  };
}
