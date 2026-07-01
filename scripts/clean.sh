#!/bin/bash

##############################################################################
# Build Cleanup Script
# For Sony Honami LineageOS builds
#
# Usage: bash clean.sh [options]
#
# Options:
#   --build-artifacts  - Remove build output (out/ directory)
#   --ccache          - Clear ccache
#   --full            - Remove everything (full clean)
#   --help            - Show this help
#
# Examples:
#   bash clean.sh --build-artifacts    # Remove ROM files
#   bash clean.sh --ccache            # Clear build cache
#   bash clean.sh --full              # Complete cleanup
##############################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

show_help() {
    cat << EOF
LineageOS Build Cleanup Script

Usage: bash clean.sh [options]

Options:
    --build-artifacts    Remove build output (out/ directory)
    --ccache            Clear ccache
    --full              Remove everything (full clean)
    --help              Show this help message

Examples:
    bash clean.sh --build-artifacts
    bash clean.sh --ccache
    bash clean.sh --full

Cleanup details:
    Build Artifacts:  Removes out/ (ROM files, ~30-50GB)
    Cache:            Clears ccache (~100GB)
    Full Clean:       Removes both

EOF
}

# Check for help flag
if [[ "$1" == "--help" || "$1" == "-h" || -z "$1" ]]; then
    show_help
    exit 0
fi

# Default: show menu if no args
if [ $# -eq 0 ]; then
    show_help
    exit 0
fi

print_header "LineageOS Build Cleanup"

# Parse arguments
CLEAN_ARTIFACTS=false
CLEAN_CACHE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --build-artifacts)
            CLEAN_ARTIFACTS=true
            shift
            ;;
        --ccache)
            CLEAN_CACHE=true
            shift
            ;;
        --full)
            CLEAN_ARTIFACTS=true
            CLEAN_CACHE=true
            shift
            ;;
        *)
            print_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Check if we're in a build directory
if [ ! -f "build/envsetup.sh" ]; then
    print_error "Not in a LineageOS build directory"
    echo "Please run this from lineage-17.1/ or lineage-18.1/"
    exit 1
fi

# Calculate space that will be freed
ARTIFACTS_SIZE=0
CACHE_SIZE=0

if [ "$CLEAN_ARTIFACTS" = true ] && [ -d "out" ]; then
    ARTIFACTS_SIZE=$(du -sh out 2>/dev/null | cut -f1)
    print_info "Build artifacts: $ARTIFACTS_SIZE"
fi

if [ "$CLEAN_CACHE" = true ] && [ -d "$HOME/.ccache" ]; then
    CACHE_SIZE=$(du -sh $HOME/.ccache 2>/dev/null | cut -f1)
    print_info "Cache size: $CACHE_SIZE"
fi

# Confirm deletion
print_warning "This will delete:"
[ "$CLEAN_ARTIFACTS" = true ] && echo "  - Build artifacts (out/) - $ARTIFACTS_SIZE"
[ "$CLEAN_CACHE" = true ] && echo "  - ccache ($CACHE_SIZE)"

read -p "Are you sure? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_info "Cleanup cancelled"
    exit 0
fi

print_header "Cleaning up..."

# Clean build artifacts
if [ "$CLEAN_ARTIFACTS" = true ]; then
    if [ -d "out" ]; then
        print_info "Removing build artifacts..."
        rm -rf out/
        print_success "Build artifacts removed"
    else
        print_warning "No build artifacts found"
    fi
fi

# Clean ccache
if [ "$CLEAN_CACHE" = true ]; then
    if command -v ccache &> /dev/null; then
        print_info "Clearing ccache..."
        ccache -C > /dev/null 2>&1
        print_success "Ccache cleared"
    else
        print_warning "ccache not installed"
    fi
fi

# Summary
print_header "Cleanup Complete!"

FREED_SPACE=$(du -sh . 2>/dev/null | cut -f1)
echo "Current directory size: $FREED_SPACE"
echo ""
echo "You can now:"
echo "  - Rebuild: m bacon"
echo "  - Sync latest: repo sync"
echo "  - Free more space: rm -rf .repo (but will need to sync again)"
echo ""

print_success "Cleanup finished!"
