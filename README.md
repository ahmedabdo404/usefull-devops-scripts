# Useful DevOps Scripts

A small collection of shell scripts for basic server and service health checks.

## Included files

- `pingServers.sh` - Ping all servers listed in `servers.txt` to verify network connectivity.
- `serverHealthCheck.sh` - Perform a health check for servers, likely using the server list in `servers.txt` or `localServers.txt`.
- `serviceHealthChecks.sh` - Check service status on servers, typically using a service list or direct commands.
- `servers.txt` - A list of remote or network servers to check.
- `localServers.txt` - A list of locally managed servers or environments.

## Usage

1. Make the scripts executable:
   ```bash
   chmod +x pingServers.sh serverHealthCheck.sh serviceHealthChecks.sh
   ```

2. Run a script:
   ```bash
   ./pingServers.sh
   ```

3. Edit `servers.txt` or `localServers.txt` to define the servers you want to monitor.

## Notes

- These scripts are written for Unix-like shells.
- Update the server list files before running the checks.
- Customize the scripts as needed for your environment.
