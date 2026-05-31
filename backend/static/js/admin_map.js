/**
 * UNIDEL Admin Dashboard - Real-Time Activity Map
 * Socket.io client for real-time location tracking visualization
 */

class AdminDashboard {
    constructor() {
        this.map = null;
        this.socket = null;
        this.sessions = new Map();
        this.markers = new Map();
        this.polylines = new Map();
        this.sessionLayers = new Map();
        this.totalPoints = 0;
        this.activeSessions = 0;
        
        // UNIDEL Sports Complex coordinates (Agbor)
        this.CENTER_LAT = 5.6650;
        this.CENTER_LNG = 6.1995;
        this.ZOOM_LEVEL = 17;
        
        // Geofence polygon
        this.GEOFENCE_BOUNDS = [
            [5.6700, 6.1940], // NW
            [5.6700, 6.2050], // NE
            [5.6600, 6.2050], // SE
            [5.6600, 6.1940], // SW
            [5.6700, 6.1940], // Close polygon
        ];
        
        // Colors (Solarized Dark)
        this.COLORS = {
            active: '#2AA198',   // cyan
            completed: '#859900', // green
            paused: '#CB4B16',   // orange
            geofence: '#073642', // base02
        };
        
        this.init();
    }
    
    async init() {
        this.initMap();
        await this.loadExistingSessions();
        this.connectSocket();
        this.setupEventListeners();
    }

    async loadExistingSessions() {
        try {
            const response = await fetch('/api/admin/sessions', { credentials: 'same-origin' });
            if (!response.ok) {
                return;
            }

            const data = await response.json();
            this.onSessionListReceived(data);
        } catch (error) {
            console.error('Failed to load existing sessions:', error);
        }
    }
    
    initMap() {
        // Initialize Leaflet map
        this.map = L.map('map').setView([this.CENTER_LAT, this.CENTER_LNG], this.ZOOM_LEVEL);
        
        // Add OpenStreetMap tiles
        L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
            attribution: '© OpenStreetMap contributors',
            maxZoom: 19,
        }).addTo(this.map);
        
        // Draw geofence
        this.drawGeofence();
    }
    
    drawGeofence() {
        const geofence = L.polyline(this.GEOFENCE_BOUNDS, {
            color: this.COLORS.geofence,
            weight: 3,
            opacity: 0.8,
            dashArray: '5, 5',
            lineCap: 'round',
        }).addTo(this.map);
        
        // Add center marker
        L.circleMarker([this.CENTER_LAT, this.CENTER_LNG], {
            radius: 6,
            fillColor: '#268BD2',
            color: '#268BD2',
            weight: 2,
            opacity: 0.8,
            fillOpacity: 0.8,
        }).addTo(this.map).bindPopup('UNIDEL Sports Complex Center');
    }
    
    connectSocket() {
        // Connect to Socket.io server
        this.socket = io('/admin', {
            reconnection: true,
            reconnectionDelay: 1000,
            reconnectionDelayMax: 5000,
            reconnectionAttempts: 5
        });
        
        // Connection events
        this.socket.on('connect', () => {
            this.updateConnectionStatus(true);
            console.log('Connected to admin dashboard');
            this.showToast('Connected to server', 'success');
        });
        
        this.socket.on('disconnect', () => {
            this.updateConnectionStatus(false);
            console.log('Disconnected from admin dashboard');
            this.showToast('Disconnected from server', 'error');
        });
        
        this.socket.on('connection_response', (data) => {
            console.log('Connection response:', data);
        });
        
        // Location update events
        this.socket.on('location_update', (data) => {
            this.onLocationUpdate(data);
        });
        
        // Session events
        this.socket.on('session_started', (data) => {
            this.onSessionStarted(data);
        });
        
        this.socket.on('session_ended', (data) => {
            this.onSessionEnded(data);
        });
        
        this.socket.on('session_list', (data) => {
            this.onSessionListReceived(data);
        });
        
        // Error handling
        this.socket.on('error', (error) => {
            console.error('Socket error:', error);
            this.showToast('Connection error', 'error');
        });
    }
    
    setupEventListeners() {
        // Clear all button
        document.getElementById('clear-btn').addEventListener('click', () => {
            if (confirm('Clear all sessions from map?')) {
                this.clearAllSessions();
            }
        });
    }
    
    onLocationUpdate(data) {
        const sessionId = data.session_id;
        
        if (!this.sessions.has(sessionId)) {
            // New session
            this.sessions.set(sessionId, {
                id: sessionId,
                userId: data.user_id || sessionId,
                athleteName: data.athlete_name || data.user_id || sessionId,
                coachId: data.coach_id || null,
                coachName: data.coach_name || null,
                status: 'active',
                startTime: new Date(),
                points: [],
                distance: 0,
                speed: Number(data.speed || 0),
                heartRate: data.heart_rate || null,
            });
            this.activeSessions++;
        }
        
        const session = this.sessions.get(sessionId);
        session.userId = data.user_id || session.userId || sessionId;
        session.athleteName = data.athlete_name || session.athleteName || session.userId;
        session.coachId = data.coach_id || session.coachId || null;
        session.coachName = data.coach_name || session.coachName || null;
        session.speed = Number(data.speed || session.speed || 0);
        session.heartRate = data.heart_rate || session.heartRate || null;
        this.totalPoints += data.location_count || 1;

        if (typeof data.latitude === 'number' && typeof data.longitude === 'number') {
            this.addLocationPoint(sessionId, data.latitude, data.longitude);
        }
        
        // Update display
        this.updateStats();
        this.updateSessionsList();
        
        // Animate the marker
        if (this.markers.has(sessionId)) {
            const marker = this.markers.get(sessionId);
            this.animateMarker(marker, sessionId);
        }
    }
    
    onSessionStarted(data) {
        const sessionId = data.session_id;
        const userId = data.user_id;
        
        console.log('Session started:', sessionId);
        
        if (!this.sessions.has(sessionId)) {
            this.sessions.set(sessionId, {
                id: sessionId,
                userId: userId,
                athleteName: data.athlete_name || userId,
                coachId: data.coach_id || null,
                coachName: data.coach_name || null,
                status: 'active',
                startTime: new Date(data.start_time),
                points: [],
                distance: 0,
                speed: 0,
                heartRate: null,
                maxSpeed: 0,
            });
            
            this.activeSessions++;
            this.updateStats();
            this.updateSessionsList();
            this.showToast(`New session: ${sessionId.substring(0, 8)}...`, 'success');
        }
    }
    
    onSessionEnded(data) {
        const sessionId = data.session_id;
        const session = this.sessions.get(sessionId);
        
        if (session) {
            session.status = 'completed';
            session.endTime = new Date(data.end_time);
            session.distance = data.total_distance || 0;
            
            this.activeSessions = Math.max(0, this.activeSessions - 1);
            this.updateStats();
            this.updateSessionsList();
            
            // Update marker color
            if (this.markers.has(sessionId)) {
                const marker = this.markers.get(sessionId);
                marker.setIcon(this.createCustomIcon(this.COLORS.completed));
            }
            
            this.showToast(`Session completed: ${sessionId.substring(0, 8)}...`, 'success');
        }
    }
    
    onSessionListReceived(data) {
        const sessions = Array.isArray(data.sessions) ? data.sessions : [];
        this.sessions.clear();
        this.markers.forEach(marker => marker.remove());
        this.markers.clear();
        this.polylines.forEach(polyline => polyline.remove());
        this.polylines.clear();
        this.activeSessions = 0;
        this.totalPoints = 0;

        sessions.forEach((session) => {
            const normalized = {
                id: session.id,
                userId: session.userId,
                athleteName: session.athleteName || session.userId,
                coachId: session.coachId || null,
                coachName: session.coachName || null,
                status: session.status || 'active',
                startTime: session.startTime ? new Date(session.startTime) : new Date(),
                points: [],
                distance: Number(session.distance || 0),
                speed: Number(session.speed || 0),
                heartRate: session.heartRate || null,
            };

            this.sessions.set(session.id, normalized);
            if (normalized.status === 'active') {
                this.activeSessions++;
            }

            const points = Array.isArray(session.points) ? session.points : [];
            points.forEach((point) => {
                this.addLocationPoint(session.id, point.lat, point.lng);
            });
        });

        this.updateStats();
        this.updateSessionsList();
    }
    
    updateStats() {
        document.getElementById('active-sessions').textContent = this.activeSessions;
        document.getElementById('total-points').textContent = this.totalPoints;
    }
    
    updateSessionsList() {
        const listContainer = document.getElementById('sessions-list');
        
        if (this.sessions.size === 0) {
            listContainer.innerHTML = `
                <div class="empty-state">
                    <p>No active sessions</p>
                </div>
            `;
            return;
        }
        
        listContainer.innerHTML = '';
        
        this.sessions.forEach((session, sessionId) => {
            const sessionElement = this.createSessionElement(session);
            listContainer.appendChild(sessionElement);
        });
    }
    
    createSessionElement(session) {
        const div = document.createElement('div');
        div.className = `session-item ${session.status}`;
        div.id = `session-${session.id}`;
        
        const startTime = new Date(session.startTime);
        const now = new Date();
        const duration = Math.floor((now - startTime) / 1000);
        const hours = Math.floor(duration / 3600);
        const minutes = Math.floor((duration % 3600) / 60);
        const seconds = duration % 60;
        const durationStr = `${String(hours).padStart(2, '0')}:${String(minutes).padStart(2, '0')}:${String(seconds).padStart(2, '0')}`;
        
        div.innerHTML = `
            <div class="session-item-header">
                <span class="session-id">${session.athleteName || session.id.substring(0, 8)}</span>
                <span class="session-status ${session.status}">${session.status.toUpperCase()}</span>
            </div>
            <div class="session-meta">
                <div class="stat-title">Coach</div>
                <div class="stat-data">${session.coachName || session.coachId || 'Unassigned'}</div>
            </div>
            <div class="session-stats">
                <div class="stat">
                    <div class="stat-title">Duration</div>
                    <div class="stat-data">${durationStr}</div>
                </div>
                <div class="stat">
                    <div class="stat-title">Distance</div>
                    <div class="stat-data">${(session.distance / 1000).toFixed(2)} km</div>
                </div>
                <div class="stat">
                    <div class="stat-title">Speed</div>
                    <div class="stat-data">${session.speed.toFixed(1)} km/h</div>
                </div>
                <div class="stat">
                    <div class="stat-title">Points</div>
                    <div class="stat-data">${session.points.length}</div>
                </div>
                <div class="stat">
                    <div class="stat-title">Heart</div>
                    <div class="stat-data">${session.heartRate ? `${session.heartRate} bpm` : 'N/A'}</div>
                </div>
            </div>
        `;
        
        div.addEventListener('click', () => {
            this.focusSession(session.id);
        });
        
        return div;
    }
    
    createCustomIcon(color) {
        return L.divIcon({
            html: `
                <div style="
                    width: 24px;
                    height: 24px;
                    background-color: ${color};
                    border: 3px solid white;
                    border-radius: 50%;
                    box-shadow: 0 2px 4px rgba(0, 0, 0, 0.3);
                "></div>
            `,
            iconSize: [24, 24],
            iconAnchor: [12, 12],
            popupAnchor: [0, -12],
        });
    }
    
    addLocationPoint(sessionId, latitude, longitude) {
        const session = this.sessions.get(sessionId);
        if (!session) return;
        
        // Add point to session
        session.points.push({ lat: latitude, lng: longitude });
        
        // Update marker
        if (this.markers.has(sessionId)) {
            this.markers.get(sessionId).setLatLng([latitude, longitude]);
            this.markers.get(sessionId).setPopupContent(this.buildMarkerPopup(session));
        } else {
            const color = session.status === 'active' ? this.COLORS.active :
                         session.status === 'completed' ? this.COLORS.completed :
                         this.COLORS.paused;
            
            const marker = L.marker([latitude, longitude], {
                icon: this.createCustomIcon(color),
            }).addTo(this.map).bindPopup(this.buildMarkerPopup(session));
            
            this.markers.set(sessionId, marker);
        }
        
        // Update polyline
        if (this.polylines.has(sessionId)) {
            this.polylines.get(sessionId).addLatLng([latitude, longitude]);
        } else {
            const polyline = L.polyline(
                session.points.map(p => [p.lat, p.lng]),
                {
                    color: this.COLORS.active,
                    weight: 3,
                    opacity: 0.7,
                }
            ).addTo(this.map);
            
            this.polylines.set(sessionId, polyline);
        }
    }

    buildMarkerPopup(session) {
        return `
            <b>${session.athleteName || session.id.substring(0, 12)}</b><br>
            Coach: ${session.coachName || session.coachId || 'Unassigned'}<br>
            Status: ${session.status}<br>
            Distance: ${(session.distance / 1000).toFixed(2)} km<br>
            Heart Rate: ${session.heartRate ? `${session.heartRate} bpm` : 'N/A'}
        `;
    }
    
    animateMarker(marker, sessionId) {
        marker.setOpacity(0.5);
        setTimeout(() => {
            marker.setOpacity(1);
        }, 300);
    }
    
    focusSession(sessionId) {
        const marker = this.markers.get(sessionId);
        if (marker) {
            this.map.setView(marker.getLatLng(), this.ZOOM_LEVEL);
            marker.openPopup();
        }
    }
    
    clearAllSessions() {
        this.sessions.clear();
        this.markers.forEach(marker => marker.remove());
        this.markers.clear();
        this.polylines.forEach(polyline => polyline.remove());
        this.polylines.clear();
        this.activeSessions = 0;
        this.totalPoints = 0;
        this.updateStats();
        this.updateSessionsList();
        this.showToast('All sessions cleared', 'success');
    }
    
    updateConnectionStatus(connected) {
        const status = document.getElementById('connection-status');
        if (connected) {
            status.textContent = 'Connected';
            status.style.color = this.COLORS.active;
        } else {
            status.textContent = 'Offline';
            status.style.color = '#DC322F';
        }
    }
    
    showToast(message, type = 'info') {
        const toast = document.getElementById('toast');
        toast.textContent = message;
        toast.className = `toast show ${type}`;
        
        setTimeout(() => {
            toast.classList.remove('show');
        }, 3000);
    }
}

// Initialize on page load
document.addEventListener('DOMContentLoaded', () => {
    const dashboard = new AdminDashboard();
    window.adminDashboard = dashboard;
});
