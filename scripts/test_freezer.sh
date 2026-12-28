#!/bin/bash
# ==============================================================================
# Tanay-OS: test_freezer.sh
# Comprehensive Test Suite for tanay-freezer (Process Suspension Engine)
# Validates:
#   1. Rapid window minimize/restore debouncing (suppresses unnecessary signals)
#   2. Sustained window minimize suspension (SIGSTOP delivered after debounce)
#   3. Window restore resumption (SIGCONT delivered immediately)
#   4. Recursive child process tree suspension and ordered resumption
#   5. Smart audio detection via PulseAudio/PipeWire (TANAY_FREEZE_AUDIO=0)
#   6. Audio cessation triggering freeze
#   7. Strict audio override (TANAY_FREEZE_AUDIO=1 forces freezing)
#   8. Multi-window PID aggregation safety
#   9. Immune infrastructure whitelist protection
#  10. Daemon exit signal trap cleanup
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
FREEZER_BIN="$REPO_ROOT/overlay/usr/local/bin/tanay-freezer"

# Colors for test output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

pass() {
    echo -e "  [${GREEN}PASS${NC}] $1"
    PASSED_TESTS=$((PASSED_TESTS + 1))
}

fail() {
    echo -e "  [${RED}FAIL${NC}] $1"
    FAILED_TESTS=$((FAILED_TESTS + 1))
}

info() {
    echo -e "${BLUE}==>${NC} $1"
}

# Create isolated test environment
TEST_TMPDIR=$(mktemp -d /tmp/tanay_freezer_suite.XXXXXX)
MOCK_BIN="$TEST_TMPDIR/bin"
mkdir -p "$MOCK_BIN"

FREEZER_DAEMON_PID=""

# Safe kill helper
safe_kill() {
    local pid="$1"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        kill -9 "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
}

# Clean up on exit
cleanup() {
    if [ -n "$FREEZER_DAEMON_PID" ] && kill -0 "$FREEZER_DAEMON_PID" 2>/dev/null; then
        kill -TERM "$FREEZER_DAEMON_PID" 2>/dev/null || true
        wait "$FREEZER_DAEMON_PID" 2>/dev/null || true
    fi
    for p in $(jobs -p 2>/dev/null || true); do
        safe_kill "$p"
    done
    rm -rf "$TEST_TMPDIR"
}
trap cleanup EXIT INT TERM

# Create mock xprop
cat << 'EOF' > "$MOCK_BIN/xprop"
#!/bin/bash
DIR="$TEST_TMPDIR"
if [ "$1" = "-root" ] && [ "$2" = "_NET_CLIENT_LIST" ]; then
    clients=""
    if [ -f "$DIR/clients.txt" ]; then
        clients=$(cat "$DIR/clients.txt" 2>/dev/null || true)
    fi
    echo "_NET_CLIENT_LIST(WINDOW): window id # $clients"
    exit 0
fi

if [ "$1" = "-id" ]; then
    win_id="$2"
    prop="$3"
    case "$prop" in
        _NET_WM_PID)
            pid=""
            if [ -f "$DIR/win_${win_id}_pid.txt" ]; then
                pid=$(cat "$DIR/win_${win_id}_pid.txt" 2>/dev/null || true)
            fi
            echo "_NET_WM_PID(CARDINAL) = $pid"
            exit 0
            ;;
        _NET_WM_STATE)
            state=""
            if [ -f "$DIR/win_${win_id}_state.txt" ]; then
                state=$(cat "$DIR/win_${win_id}_state.txt" 2>/dev/null || true)
            fi
            echo "_NET_WM_STATE(ATOM) = $state"
            exit 0
            ;;
    esac
fi
exit 0
EOF
chmod +x "$MOCK_BIN/xprop"

# Create mock pactl
cat << 'EOF' > "$MOCK_BIN/pactl"
#!/bin/bash
DIR="$TEST_TMPDIR"
if [ "${1:-}" = "list" ] && [ "${2:-}" = "sink-inputs" ]; then
    if [ -f "$DIR/audio_pids.txt" ]; then
        idx=1
        while IFS= read -r pid || [ -n "$pid" ]; do
            [ -z "$pid" ] && continue
            echo "Sink Input #$idx"
            echo "	Driver: PipeWire"
            echo "	Corked: no"
            echo "	Mute: no"
            echo "	Properties:"
            echo "		application.name = \"MockAudioApp\""
            echo "		application.process.id = \"$pid\""
            idx=$((idx + 1))
        done < "$DIR/audio_pids.txt"
    fi
    exit 0
fi
exit 0
EOF
chmod +x "$MOCK_BIN/pactl"

# Environment for running tanay-freezer
export PATH="$MOCK_BIN:$PATH"
export DISPLAY=":99"
export TEST_TMPDIR

# Helper functions for tests
get_proc_state() {
    local pid="$1"
    if [ -f "/proc/$pid/status" ]; then
        awk '/^State:/ {print $2}' "/proc/$pid/status" 2>/dev/null || echo "DEAD"
    else
        echo "DEAD"
    fi
}

wait_for_state() {
    local pid="$1"
    local expected="$2"
    local max_wait="${3:-1.5}"
    local count=0
    local max_count
    max_count=$(awk "BEGIN {print int($max_wait * 20)}")

    while [ "$count" -lt "$max_count" ]; do
        local state
        state=$(get_proc_state "$pid")
        if [ "$state" = "$expected" ]; then
            return 0
        fi
        sleep 0.05
        count=$((count + 1))
    done
    return 1
}

set_client_windows() {
    echo "$*" > "$TEST_TMPDIR/clients.txt"
}

set_window_info() {
    local win_id="$1"
    local pid="$2"
    local state="${3:-}"
    echo "$pid" > "$TEST_TMPDIR/win_${win_id}_pid.txt"
    echo "$state" > "$TEST_TMPDIR/win_${win_id}_state.txt"
}

set_window_state() {
    local win_id="$1"
    local state="${2:-}"
    echo "$state" > "$TEST_TMPDIR/win_${win_id}_state.txt"
}

set_audio_pid() {
    echo "$1" > "$TEST_TMPDIR/audio_pids.txt"
}

clear_audio() {
    rm -f "$TEST_TMPDIR/audio_pids.txt"
}

clear_windows() {
    rm -f "$TEST_TMPDIR"/win_* "$TEST_TMPDIR/clients.txt"
}

start_freezer_daemon() {
    local freeze_audio="${1:-0}"
    local debounce="${2:-0.2}"
    local interval="${3:-0.05}"

    if [ -n "$FREEZER_DAEMON_PID" ] && kill -0 "$FREEZER_DAEMON_PID" 2>/dev/null; then
        kill -TERM "$FREEZER_DAEMON_PID" 2>/dev/null || true
        wait "$FREEZER_DAEMON_PID" 2>/dev/null || true
    fi

    TANAY_FREEZE_AUDIO="$freeze_audio" \
    TANAY_FREEZE_DEBOUNCE_SECS="$debounce" \
    TANAY_FREEZE_INTERVAL="$interval" \
    TANAY_FREEZE_VERBOSE="0" \
    "$FREEZER_BIN" &
    FREEZER_DAEMON_PID=$!
    sleep 0.1
}

stop_freezer_daemon() {
    if [ -n "$FREEZER_DAEMON_PID" ] && kill -0 "$FREEZER_DAEMON_PID" 2>/dev/null; then
        kill -TERM "$FREEZER_DAEMON_PID" 2>/dev/null || true
        wait "$FREEZER_DAEMON_PID" 2>/dev/null || true
        FREEZER_DAEMON_PID=""
    fi
}

echo "=============================================================================="
echo " Running Tanay-OS tanay-freezer Test Suite"
echo "=============================================================================="

# ------------------------------------------------------------------------------
# Test 1: Debouncing Rapid Minimize & Restore
# ------------------------------------------------------------------------------
info "Test 1: Debouncing - Rapid Minimize and Restore does NOT send SIGSTOP"
clear_windows
clear_audio
start_freezer_daemon 0 0.3 0.05

sleep 100 &
TEST_PID1=$!
set_client_windows "0x101"
set_window_info "0x101" "$TEST_PID1" "_NET_WM_STATE_HIDDEN"

# Wait less than debounce time (0.3s)
sleep 0.12
# Restore window before debounce expires
set_window_state "0x101" ""

# Wait past debounce time
sleep 0.25
STATE1=$(get_proc_state "$TEST_PID1")
if [ "$STATE1" = "S" ] || [ "$STATE1" = "R" ]; then
    pass "Process stayed active (State: $STATE1), debounce prevented premature SIGSTOP"
else
    fail "Process was unexpectedly stopped or killed (State: $STATE1)"
fi
safe_kill "$TEST_PID1"

# ------------------------------------------------------------------------------
# Test 2: Sustained Minimize Freezes Process
# ------------------------------------------------------------------------------
info "Test 2: Sustained Minimize - Process is frozen after debounce expires"
clear_windows
sleep 100 &
TEST_PID2=$!
set_client_windows "0x102"
set_window_info "0x102" "$TEST_PID2" "_NET_WM_STATE_HIDDEN"

if wait_for_state "$TEST_PID2" "T" 1.0; then
    pass "Process transitioned to stopped (State: T) after debounce delay"
else
    STATE2=$(get_proc_state "$TEST_PID2")
    fail "Process was not stopped (State: $STATE2, expected T)"
fi

# ------------------------------------------------------------------------------
# Test 3: Restoring Window Resumes Process
# ------------------------------------------------------------------------------
info "Test 3: Window Restoration - Minimized process is resumed via SIGCONT"
set_window_state "0x102" ""
if wait_for_state "$TEST_PID2" "S" 1.0; then
    pass "Process resumed immediately upon window restore (State: S)"
else
    STATE3=$(get_proc_state "$TEST_PID2")
    fail "Process remained stopped or killed (State: $STATE3, expected S)"
fi
safe_kill "$TEST_PID2"

# ------------------------------------------------------------------------------
# Test 4: Recursive Child Process Tree Suspension & Ordered Resumption
# ------------------------------------------------------------------------------
info "Test 4: Child Process Tree - Parent and all child processes suspended & resumed"
clear_windows
# Spawn a python parent process that spawns children (python is not immune)
python3 -c '
import subprocess, time, sys
p1 = subprocess.Popen(["sleep", "100"])
p2 = subprocess.Popen(["sleep", "100"])
with open(sys.argv[1], "w") as f:
    f.write(f"{p1.pid} {p2.pid}")
p1.wait()
' "$TEST_TMPDIR/children.txt" &
PARENT_PID=$!
sleep 0.25
CHILD_PIDS=$(cat "$TEST_TMPDIR/children.txt" 2>/dev/null || true)
C1=$(echo "$CHILD_PIDS" | awk '{print $1}')
C2=$(echo "$CHILD_PIDS" | awk '{print $2}')

set_client_windows "0x104"
set_window_info "0x104" "$PARENT_PID" "_NET_WM_STATE_HIDDEN"

if wait_for_state "$PARENT_PID" "T" 1.0 && wait_for_state "$C1" "T" 1.0 && wait_for_state "$C2" "T" 1.0; then
    pass "Parent ($PARENT_PID) and children ($C1, $C2) all received SIGSTOP (State: T)"
else
    P_STATE=$(get_proc_state "$PARENT_PID")
    C1_STATE=$(get_proc_state "$C1")
    C2_STATE=$(get_proc_state "$C2")
    fail "Incomplete tree suspension: Parent=$P_STATE, C1=$C1_STATE, C2=$C2_STATE"
fi

# Restore window
set_window_state "0x104" ""
if wait_for_state "$PARENT_PID" "S" 1.0 && wait_for_state "$C1" "S" 1.0 && wait_for_state "$C2" "S" 1.0; then
    pass "Parent and all children resumed cleanly (State: S)"
else
    P_STATE_RESTORE=$(get_proc_state "$PARENT_PID")
    C1_STATE_RESTORE=$(get_proc_state "$C1")
    C2_STATE_RESTORE=$(get_proc_state "$C2")
    fail "Resumption failed: Parent=$P_STATE_RESTORE, C1=$C1_STATE_RESTORE, C2=$C2_STATE_RESTORE"
fi
safe_kill "$PARENT_PID"
safe_kill "$C1"
safe_kill "$C2"

# ------------------------------------------------------------------------------
# Test 5: Smart Audio Detection - Active Audio Inhibits Freezing
# ------------------------------------------------------------------------------
info "Test 5: Smart Audio Detection (TANAY_FREEZE_AUDIO=0) - Active audio inhibits freeze"
clear_windows
sleep 100 &
AUDIO_PID=$!
set_audio_pid "$AUDIO_PID"
set_client_windows "0x105"
set_window_info "0x105" "$AUDIO_PID" "_NET_WM_STATE_HIDDEN"

sleep 0.45
AUDIO_STATE=$(get_proc_state "$AUDIO_PID")
if [ "$AUDIO_STATE" = "S" ] || [ "$AUDIO_STATE" = "R" ]; then
    pass "Process playing audio was NOT frozen (State: $AUDIO_STATE)"
else
    fail "Process playing audio was unexpectedly frozen (State: $AUDIO_STATE)"
fi

# ------------------------------------------------------------------------------
# Test 6: Audio Cessation - Stopping Audio Triggers Freezing
# ------------------------------------------------------------------------------
info "Test 6: Audio Cessation - When playback stops, process is frozen"
clear_audio
if wait_for_state "$AUDIO_PID" "T" 1.0; then
    pass "Process transitioned to frozen (State: T) after audio stream stopped"
else
    AUDIO_STOPPED_STATE=$(get_proc_state "$AUDIO_PID")
    fail "Process was not frozen after audio stopped (State: $AUDIO_STOPPED_STATE)"
fi
safe_kill "$AUDIO_PID"

# ------------------------------------------------------------------------------
# Test 7: Strict Mode (TANAY_FREEZE_AUDIO=1) Freezes Audio Apps
# ------------------------------------------------------------------------------
info "Test 7: Strict Mode (TANAY_FREEZE_AUDIO=1) - Audio apps ARE frozen"
clear_windows
start_freezer_daemon 1 0.2 0.05
sleep 100 &
STRICT_AUDIO_PID=$!
set_audio_pid "$STRICT_AUDIO_PID"
set_client_windows "0x107"
set_window_info "0x107" "$STRICT_AUDIO_PID" "_NET_WM_STATE_HIDDEN"

if wait_for_state "$STRICT_AUDIO_PID" "T" 1.0; then
    pass "Strict mode froze audio-playing process as configured (State: T)"
else
    STRICT_STATE=$(get_proc_state "$STRICT_AUDIO_PID")
    fail "Strict mode failed to freeze process (State: $STRICT_STATE)"
fi
safe_kill "$STRICT_AUDIO_PID"
clear_audio

# ------------------------------------------------------------------------------
# Test 8: Multi-Window PID Aggregation Safety
# ------------------------------------------------------------------------------
info "Test 8: Multi-Window Safety - Process kept active if ANY window is visible"
start_freezer_daemon 0 0.2 0.05
clear_windows
sleep 100 &
MULTI_PID=$!
set_client_windows "0x201 0x202"
set_window_info "0x201" "$MULTI_PID" "_NET_WM_STATE_HIDDEN"  # Window 1 minimized
set_window_info "0x202" "$MULTI_PID" ""                      # Window 2 VISIBLE

sleep 0.35
MULTI_STATE1=$(get_proc_state "$MULTI_PID")
if [ "$MULTI_STATE1" = "S" ] || [ "$MULTI_STATE1" = "R" ]; then
    pass "PID kept active while Window 2 remains visible (State: $MULTI_STATE1)"
else
    fail "PID was prematurely frozen despite visible window (State: $MULTI_STATE1)"
fi

# Now minimize Window 2 as well
set_window_state "0x202" "_NET_WM_STATE_HIDDEN"
if wait_for_state "$MULTI_PID" "T" 1.0; then
    pass "PID frozen once ALL its windows are hidden (State: T)"
else
    MULTI_STATE2=$(get_proc_state "$MULTI_PID")
    fail "PID was not frozen when all windows hidden (State: $MULTI_STATE2)"
fi

# Restore Window 1
set_window_state "0x201" ""
if wait_for_state "$MULTI_PID" "S" 1.0; then
    pass "PID resumed when any window is restored (State: S)"
else
    MULTI_STATE3=$(get_proc_state "$MULTI_PID")
    fail "PID failed to resume on partial restore (State: $MULTI_STATE3)"
fi
safe_kill "$MULTI_PID"

# ------------------------------------------------------------------------------
# Test 9: Immune Infrastructure Whitelist Protection
# ------------------------------------------------------------------------------
info "Test 9: Whitelist - Immune system processes are NEVER frozen"
clear_windows
# Use current test shell PID ($$) which is bash (immune)
IMMUNE_PID=$$
set_client_windows "0x301"
set_window_info "0x301" "$IMMUNE_PID" "_NET_WM_STATE_HIDDEN"

sleep 0.3
IMMUNE_STATE=$(get_proc_state "$IMMUNE_PID")
if [ "$IMMUNE_STATE" = "R" ] || [ "$IMMUNE_STATE" = "S" ]; then
    pass "Immune process ($IMMUNE_PID) was protected from suspension (State: $IMMUNE_STATE)"
else
    fail "Immune process was suspended! (State: $IMMUNE_STATE)"
fi

# ------------------------------------------------------------------------------
# Test 10: Daemon Termination Signal Trap Cleanup
# ------------------------------------------------------------------------------
info "Test 10: Exit Trap - Freezer resumes all processes when daemon terminates"
clear_windows
sleep 100 &
CLEANUP_PID=$!
set_client_windows "0x401"
set_window_info "0x401" "$CLEANUP_PID" "_NET_WM_STATE_HIDDEN"

if wait_for_state "$CLEANUP_PID" "T" 1.0; then
    # Terminate freezer daemon
    stop_freezer_daemon
    if wait_for_state "$CLEANUP_PID" "S" 1.0; then
        pass "Freezer daemon cleanly resumed frozen process on SIGTERM (State: S)"
    else
        AFTER_EXIT_STATE=$(get_proc_state "$CLEANUP_PID")
        fail "Process was left frozen after daemon termination (State: $AFTER_EXIT_STATE)"
    fi
else
    fail "Setup error: PID not frozen before daemon termination test"
fi
safe_kill "$CLEANUP_PID"

# ------------------------------------------------------------------------------
# Summary
# ------------------------------------------------------------------------------
TOTAL_TESTS=$((PASSED_TESTS + FAILED_TESTS))
echo "=============================================================================="
echo " Test Results: $PASSED_TESTS / $TOTAL_TESTS Passed, $FAILED_TESTS Failed"
echo "=============================================================================="

if [ "$FAILED_TESTS" -eq 0 ]; then
    echo -e "${GREEN}All freezer tests passed successfully!${NC}"
    exit 0
else
    echo -e "${RED}Some freezer tests failed.${NC}"
    exit 1
fi
