{
  flake.nixosModules.localLlm =
    { pkgs, ... }:
    {
      services.ollama = {
        enable = true;
        package = pkgs.ollama-rocm;

        host = "127.0.0.1";
        port = 11434;

        environmentVariables = {
          OLLAMA_CONTEXT_LENGTH = "32768";
          OLLAMA_NUM_PARALLEL = "1";
          OLLAMA_MAX_LOADED_MODELS = "1";
          OLLAMA_KEEP_ALIVE = "10m";
        };
      };

      environment.systemPackages = [ pkgs.amdgpu_top ];
    };

  flake.homeModules.localLlm =
    { lib, osConfig, ... }:
    let
      ollama = osConfig.services.ollama;
    in
    {
      # Ollama advertises each model's native context, which can exceed the server limit.
      programs.opencode.settings.providers.ollama.models = lib.genAttrs ollama.loadModels (_: {
        limit.context = lib.toInt ollama.environmentVariables.OLLAMA_CONTEXT_LENGTH;
      });
    };
}
