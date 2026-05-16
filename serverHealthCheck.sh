#!/usr/bin/env bash

# DevOps capstone script: perform basic health checks on remote servers over SSH.
# Usage: ./serverHealthCheck.sh -f <server_list_file> -u <remote_user>
#
# The script reads a server list file, then connects to each host and collects
# uptime, disk usage, memory usage, and simple SSH authentication failure counts.

# --- 1: Enable strict Bash behavior ---
# set -e: exit immediately if any command returns a non-zero status
# set -u: treat unset variables as an error and exit immediately
# set -o pipefail: cause a pipeline to fail if any command in the pipeline fails
set -euo pipefail

# --- 2: Temporary log file ---
# Create a secure temporary file for runtime logging and preserve its path.
# The file is removed when the script exits or is interrupted.
LOG_FILE=$(mktemp /tmp/server_health.XXXXXX)
readonly LOG_FILE

# --- Function Definitions ---

# Log an informational message to stdout and append it to the shared log file.
log_info(){
    echo "[INFO] $1" | tee -a "$LOG_FILE"
}

# Log an error message to stderr and append it to the shared log file.
log_error(){
    # Redirect the error message to stderr while still writing to the log file.
    echo "[ERROR] $1" | tee -a "$LOG_FILE" >&2
}

cleanup(){
    # Remove the temporary log file when the script exits or is interrupted.
    echo "Cleaning up temp file $LOG_FILE"
    rm -f "$LOG_FILE"
}

print_usage(){
    echo "Usage: $0 -f <server_list_file> -u <remote_user>"
    echo "-f: Path to a file containing a list of servers (one per line)."
    echo "-u: The remote SSH user to connect as."
    echo "-h: Display this help message."
}

check_server() {
	local server="$1"
	local user="$2"

	log_info "--- Checking server: $server ---"
	log_info "Connecting to ${user}@${server}"

    # Run a remote command block over SSH so all checks happen in one connection.
    # The commands below execute on the remote host and produce a compact status report.
    ssh -n -o ConnectTimeout=5 "${user}@${server}" << 'EOF'
		# 1. Uptime Check
		echo "--- System Uptime ---"
		uptime
		
		# 2. Disk Check (Root partition)
		echo "--- Disk Usage (Root /) ---"
		# NR==2 means print only the second line of df output
		df -h / | awk 'NR==2 {print "Used: " $5 " (" $3 "/" $2 ")"}'
		
		# 3. Memory Check
		echo "--- Memory Usage ---"
		free -m | awk 'NR==2 {
						printf "Used: %sMB / Total: %sMB (%.2f%%)\n", $3, $2, ($3/$2)*100
		}'
		
        # 4. Security Check (SSH authentication failures)
        echo "--- Security (SSH) ---"
        AUTH_LOG="/var/log/auth.log"
		if [[ -f "$AUTH_LOG" ]]; then
						count=$(grep -c "Failed password" "$AUTH_LOG")
						echo "Failed SSH Attempts: $count"
		else
						echo "Failed SSH Attempts: auth log not found."
		fi
EOF
	log_info "--- Finished checking $server ---" 
}

# Main function: core logic
main() {
	local server_file=""
	local remote_user=""

    # --- Parse command line options ---
    while getopts ":f:u:h" opt; do
		case "$opt" in
			f)
				server_file="$OPTARG"
				;;
			u)
				remote_user="$OPTARG"
				;;
			h)
				print_usage
				exit 0
				;;
			\?) #invalid flag
				log_error "Invalid option: -$OPTARG"
				print_usage
				exit 1
				;;
			:) #missing value of flag
				log_error "Option -$OPTARG requires an argument"
                                print_usage
                                exit 2
                                ;;
		esac
	done

    # --- Input validation ---
    if [[ -z "$server_file" || -z "$remote_user" ]]; then
		log_error "Missing required argument"
		print_usage
		exit 1
	fi

	if [[ ! -f "$server_file" ]]; then
		log_error "Server file not found : $server_file"
		exit 1
	fi

	log_info "Starting health checks..."
	# Define an empty array to hold the servers
	declare -a servers=()

    # --- Read server list and populate the array ---
    while IFS= read -r line ; do
		# skip empty lines and comments
		if [[ -z "$line" || "$line" == \#* ]]; then
			continue
		fi

		# Add the server to array
		servers+=("$line")
	done < "$server_file"
	
    # Verify we loaded at least one server from the list
    if [[ ${#servers[@]} -eq 0 ]]; then
		log_error "No servers found in $server_file, Exiting..."
		exit 1
	fi

    # All servers have been loaded; perform checks for each host.
    log_info "Found ${#servers[@]} servers to check, Starting..."

	log_info "Configurations are valid. Starting health checks."

	for server in "${servers[@]}"; do
		check_server "$server" "$remote_user"
	done
	log_info "All health checks completed."
}

# Ensure the temporary log file is removed when the script exits or receives an interrupt.
trap cleanup EXIT INT TERM

echo "Script Started. Log file created at: $LOG_FILE"
main "$@"
