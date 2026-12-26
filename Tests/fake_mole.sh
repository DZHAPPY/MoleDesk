#!/bin/bash
# Test double for AppModel integration tests. It never touches the real system.
set -u
FX="${MOLEDESK_FAKE_FIXTURES:?fixture directory missing}"

case "${1:-}" in
    --version)
        printf '\nMole version 9.9.9-test\nmacOS: test\n'
        ;;
    status)
        /bin/cat "$FX/status.json"
        ;;
    history)
        /bin/cat "$FX/history.json"
        ;;
    clean)
        if [[ "${2:-}" == "--dry-run" ]]; then
            /bin/cat "$FX/clean-dry-run.txt"
        else
            printf '\nCleanup complete\nRemoved: 1.51GB · 12 items\n'
        fi
        ;;
    optimize)
        if [[ "${2:-}" == "--dry-run" ]]; then
            /bin/cat "$FX/optimize-dry-run.txt"
        else
            printf '\nOptimization Complete\nApplied 3 optimizations\n'
        fi
        ;;
    installer)
        /bin/cat "$FX/installer-dry-run.txt"
        ;;
    slim)
        /bin/cat "$FX/slim-dry-run.txt"
        ;;
    purge)
        printf '○ DRY RUN MODE, No project artifacts will be removed\n\nNo items selected\n'
        ;;
    uninstall)
        if [[ "${2:-}" == "--list" ]]; then
            /bin/cat "$FX/apps.json"
        else
            /bin/sleep 0.35
            printf '○ DRY RUN MODE, demo uninstall preview for %s\n' "${@: -1}"
        fi
        ;;
    *)
        printf 'fake_mole: unexpected arguments: %s\n' "$*" >&2
        exit 64
        ;;
esac
