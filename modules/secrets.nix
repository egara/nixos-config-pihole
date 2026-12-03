{
  config,
  ...
}:

{
  sops = {
    defaultSopsFile = ../secrets/secrets.yaml;
    age.keyFile = "/var/lib/sops-nix/key.txt";

    secrets = {
      DUCKDNS_TOKEN = { };
      CF_DNS_API_TOKEN = { };
      TRAEFIK_BASICAUTH_USERS = { };
      SETTINGS_ENCRYPTION_KEY = { };
      DUPLICATI_WEBSERVICE_PASSWORD = { };
    };

    # Render .env files in /run/secrets/rendered/ (RAM tmpfs, never in /nix/store)
    templates = {
      "traefik.env".content = ''
        DUCKDNS_TOKEN=${config.sops.placeholder.DUCKDNS_TOKEN}
        CF_DNS_API_TOKEN=${config.sops.placeholder.CF_DNS_API_TOKEN}
        TRAEFIK_BASICAUTH_USERS=${config.sops.placeholder.TRAEFIK_BASICAUTH_USERS}
      '';

      "duplicati.env".content = ''
        SETTINGS_ENCRYPTION_KEY=${config.sops.placeholder.SETTINGS_ENCRYPTION_KEY}
        DUPLICATI_WEBSERVICE_PASSWORD=${config.sops.placeholder.DUPLICATI_WEBSERVICE_PASSWORD}
      '';
    };
  };
}
