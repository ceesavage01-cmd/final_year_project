#!/bin/bash
# UNIDEL Activity Tracker - Startup Script

echo "🚀 Starting UNIDEL Activity Tracker System..."
echo ""

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Backend
echo -e "${BLUE}[1/2] Starting Flask Backend...${NC}"
cd backend
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt > /dev/null 2>&1

# Check if database exists
if ! psql -lqt | cut -d \| -f 1 | grep -qw unidel_tracker; then
    echo "Creating PostgreSQL database..."
    createdb unidel_tracker
fi

echo -e "${GREEN}✓ Backend ready${NC}"
python app.py &
BACKEND_PID=$!

echo ""
sleep 2

# Frontend
echo -e "${BLUE}[2/2] Starting Flutter Frontend...${NC}"
cd ../frontend/unidel_tracker
flutter pub get > /dev/null 2>&1
echo -e "${GREEN}✓ Dependencies ready${NC}"

# Run appropriate command based on platform
if [[ "$OSTYPE" == "darwin"* ]]; then
    flutter run -d macos
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    flutter run -d linux
elif [[ "$OSTYPE" == "msys" ]] || [[ "$OSTYPE" == "cygwin" ]]; then
    flutter run -d windows
else
    flutter run
fi

# Cleanup
kill $BACKEND_PID 2>/dev/null
