#!/bin/bash
# PTY test double. It never touches real applications or user files.
set -u
trap 'exit 130' INT TERM
HERE="$(cd "$(dirname "$0")" && pwd)"
FX="$HERE/Fixtures"
APPS_DIR="${MOLEDESK_TEST_APPS_DIR:-$HERE/../build/uninstall-test-apps}"

case "${1:-}" in
    --version)
        printf '\nMole version 9.9.9-pty\nmacOS: test\n'
        ;;
    status)
        /bin/cat "$FX/status.json"
        ;;
    history)
        /bin/cat "$FX/history.json"
        ;;
    uninstall)
        if [[ "${2:-}" == "--list" ]]; then
            if [[ -f "$APPS_DIR/.removed-demo" ]]; then
                printf '[{"name":"Admin Demo","bundle_id":"com.example.admindemo","source":"App","uninstall_name":"Admin Demo","path":"%s/Admin Demo.app","size":"1.0MB"},{"name":"NoPrompt Demo","bundle_id":"com.example.noprompt","source":"App","uninstall_name":"NoPrompt Demo","path":"%s/NoPrompt Demo.app","size":"2.0MB"},{"name":"Another App","bundle_id":"com.example.another","source":"App","uninstall_name":"Another App","path":"%s/Another App.app","size":"24.1MB"}]\n' "$APPS_DIR" "$APPS_DIR" "$APPS_DIR"
            else
                printf '[{"name":"Demo App","bundle_id":"com.example.demo","source":"App","uninstall_name":"Demo App","path":"%s/Demo App.app","size":"128.5MB"},{"name":"Admin Demo","bundle_id":"com.example.admindemo","source":"App","uninstall_name":"Admin Demo","path":"%s/Admin Demo.app","size":"1.0MB"},{"name":"NoPrompt Demo","bundle_id":"com.example.noprompt","source":"App","uninstall_name":"NoPrompt Demo","path":"%s/NoPrompt Demo.app","size":"2.0MB"},{"name":"Another App","bundle_id":"com.example.another","source":"App","uninstall_name":"Another App","path":"%s/Another App.app","size":"24.1MB"}]\n' "$APPS_DIR" "$APPS_DIR" "$APPS_DIR" "$APPS_DIR"
            fi
            exit 0
        fi
        app_name="${@: -1}"
        if [[ " $* " == *" --dry-run "* ]]; then
            printf '○ DRY RUN MODE, No app files or settings will be modified\n\n'
            printf 'Files to be removed:\n'
            printf '✓ %s/%s.app\n' "$APPS_DIR" "$app_name"
            printf '\nDry run complete; the list above is the plan and no apps were removed.\n'
            exit 0
        fi
        case "$app_name" in
            "NoPrompt Demo")
                printf 'No matching applications found.\n'
                exit 1
                ;;
            "Admin Demo")
                printf 'Files to be removed:\n  ✓ %s/Admin Demo.app\n\n' "$APPS_DIR"
                printf 'Remove 1 app, 1MB  Enter confirm, ESC cancel: '
                IFS= read -r -s -n1 key || exit 3
                printf '\nAdmin required to uninstall selected apps\nPassword: '
                /bin/sleep 20
                printf '\nERROR: runner supplied input after admin prompt\n'
                exit 9
                ;;
            "Demo App")
                printf 'Files to be removed:\n  ✓ %s/Demo App.app\n\n' "$APPS_DIR"
                printf 'Remove 1 app, 19.7MB  Enter confirm, ESC cancel: '
                IFS= read -r -s -n1 key || exit 3
                case "${key:-}" in
                    $'\r' | $'\n' | '') ;;
                    *) printf '\nCancelled\n'; exit 2 ;;
                esac
                printf '\nUninstalling Demo App...\n'
                /bin/sleep 0.15
                printf 'Removed 1 app · 19.7MB: Demo App\n'
                touch "$APPS_DIR/.removed-demo"
                printf 'Uninstall complete\n'
                exit 0
                ;;
            *)
                printf 'Unexpected app in fake PTY engine: %s\n' "$app_name" >&2
                exit 64
                ;;
        esac
        ;;
    *)
        printf 'fake_pty_mole: unexpected arguments: %s\n' "$*" >&2
        exit 64
        ;;
esac
