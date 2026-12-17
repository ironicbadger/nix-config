{ lib, ... }:
{
  # The app firewall is what generates many of the "accept incoming connections"
  # prompts. This trades that friction for less host-side network protection.
  networking.applicationFirewall.enable = false;

  system.defaults = {
    NSGlobalDomain.NSAutomaticCapitalizationEnabled = false;
    NSGlobalDomain.NSAutomaticDashSubstitutionEnabled = false;
    NSGlobalDomain.NSAutomaticInlinePredictionEnabled = false;
    NSGlobalDomain.NSAutomaticPeriodSubstitutionEnabled = false;
    NSGlobalDomain.NSAutomaticQuoteSubstitutionEnabled = false;
    NSGlobalDomain.NSAutomaticSpellingCorrectionEnabled = false;
    NSGlobalDomain.NSAutomaticWindowAnimationsEnabled = false;
    NSGlobalDomain.NSScrollAnimationEnabled = false;

    CustomSystemPreferences = {
      "com.apple.CrashReporter" = {
        DialogType = "none";
      };
    };

    CustomUserPreferences = {
      "com.apple.CrashReporter" = {
        DialogType = "none";
      };
      "com.apple.SubmitDiagInfo" = {
        AutoSubmit = false;
      };
    };
  };

  # On recent macOS, spctl --global-disable only reveals the Anywhere option.
  # Generate a removable profile for one-time approval in Device Management.
  # Keep the identifiers stable so future versions replace the same profile.
  environment.etc."nix-darwin/gatekeeper.mobileconfig".text = lib.generators.toPlist { escape = true; } {
    PayloadType = "Configuration";
    PayloadVersion = 1;
    PayloadScope = "System";
    PayloadIdentifier = "local.nix-darwin.gatekeeper";
    PayloadUUID = "2B762D58-A7C7-486D-9514-C212D72F963D";
    PayloadDisplayName = "Disable Gatekeeper assessments";
    PayloadDescription = "Allows apps from unidentified developers for all users on this Mac. This reduces protection against untrusted downloads.";
    PayloadContent = [
      {
        PayloadType = "com.apple.systempolicy.control";
        PayloadVersion = 1;
        PayloadIdentifier = "local.nix-darwin.gatekeeper.control";
        PayloadUUID = "ED3C2127-0A15-4C09-8A9E-F56BC0E0CCD4";
        PayloadDisplayName = "Gatekeeper";
        EnableAssessment = false;
      }
    ];
  };
}
