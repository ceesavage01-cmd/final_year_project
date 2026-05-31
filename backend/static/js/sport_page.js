(function () {
    const sport = document.body.dataset.sport || 'Football';
    const shape = document.body.dataset.shape || 'field';

    const splash = document.getElementById('splash');
    const splashMeter = document.getElementById('splash-meter');

    const startBtn = document.getElementById('start-session');
    const pauseBtn = document.getElementById('pause-session');
    const stopBtn = document.getElementById('stop-session');
    const demoGpsBtn = document.getElementById('toggle-demo-gps');
    const athleteIdInput = document.getElementById('athlete-id');
    const athleteNameInput = document.getElementById('athlete-name');
    const coachIdInput = document.getElementById('coach-id');
    const coachNameInput = document.getElementById('coach-name');
    const deviceIdInput = document.getElementById('device-id');
    const statusSession = document.getElementById('tracking-session-id');
    const statusLocation = document.getElementById('tracking-location');
    const statusUpdated = document.getElementById('tracking-last-update');
    const statusMessage = document.getElementById('tracking-message');

    const metricSessions = document.getElementById('metric-sessions');
    const metricGps = document.getElementById('metric-gps');
    const metricRisk = document.getElementById('metric-risk');
    const metricGeofence = document.getElementById('metric-geofence');
    const metricCritical = document.getElementById('metric-critical');
    const metricWarning = document.getElementById('metric-warning');
    const metricHighHr = document.getElementById('metric-high-hr');
    const metricSignal = document.getElementById('metric-signal');
    const metricLatency = document.getElementById('metric-latency');

    const roster = document.getElementById('athlete-roster');
    const eventFeed = document.getElementById('event-feed');
    const canvas = document.getElementById('arena-canvas');
    const ctx = canvas.getContext('2d');

    let runtime = { tracking_active: false, paused: false, session_id: null };
    let watchId = null;
    let flushTimer = null;
    let sendingTelemetry = false;
    let demoMode = false;
    let demoTimer = null;
    let demoPosition = { latitude: 5.6650, longitude: 6.1995 };
    const pendingLocations = [];

    function defaultAthleteId() {
        return `${sport.toLowerCase()}_${Math.floor(Date.now() / 1000)}`;
    }

    function defaultDeviceId() {
        return `browser_${navigator.platform || 'web'}_${Math.floor(Math.random() * 10000)}`;
    }

    function setMessage(message, level) {
        if (!statusMessage) return;
        statusMessage.textContent = message || 'Ready';
        statusMessage.classList.remove('ok', 'warn', 'error');
        if (level) statusMessage.classList.add(level);
    }

    function setTrackingStatus(position) {
        if (statusSession) {
            statusSession.textContent = runtime.session_id || 'None';
        }
        if (statusLocation) {
            if (position) {
                statusLocation.textContent = `${position.coords.latitude.toFixed(6)}, ${position.coords.longitude.toFixed(6)}`;
            } else {
                statusLocation.textContent = '--';
            }
        }
        if (statusUpdated) {
            statusUpdated.textContent = new Date().toLocaleTimeString();
        }
    }

    function runSplash() {
        if (!splash || !splashMeter) return;

        if (document.body.dataset.page === 'sport') {
            splash.classList.add('hidden');
            splash.style.display = 'none';
            return;
        }

        const key = `sportSplash_${sport}`;
        if (sessionStorage.getItem(key) === '1') {
            splash.classList.add('hidden');
            splash.style.display = 'none';
            return;
        }

        let value = 0;
        const timer = setInterval(() => {
            value = Math.min(100, value + Math.floor(Math.random() * 18) + 10);
            splashMeter.textContent = `${value}%`;
            if (value >= 100) clearInterval(timer);
        }, 36);

        setTimeout(() => {
            splash.classList.add('hidden');
            sessionStorage.setItem(key, '1');
            setTimeout(() => { splash.style.display = 'none'; }, 360);
        }, 420);
    }

    function drawBase() {
        const w = canvas.width;
        const h = canvas.height;
        ctx.clearRect(0, 0, w, h);
        ctx.fillStyle = '#0e315e';
        ctx.fillRect(0, 0, w, h);

        ctx.strokeStyle = 'rgba(178,215,255,0.44)';
        ctx.lineWidth = 2;

        if (shape === 'field') {
            ctx.strokeRect(24, 20, w - 48, h - 40);
            ctx.beginPath();
            ctx.moveTo(w / 2, 20);
            ctx.lineTo(w / 2, h - 20);
            ctx.stroke();
        } else if (shape === 'track') {
            ctx.beginPath();
            ctx.ellipse(w / 2, h / 2, w / 2.8, h / 3.1, 0, 0, Math.PI * 2);
            ctx.stroke();
        } else {
            ctx.strokeRect(32, 22, w - 64, h - 44);
            ctx.beginPath();
            ctx.arc(w / 2, h / 2, 25, 0, Math.PI * 2);
            ctx.stroke();
        }
    }

    function drawAthletes(athletes) {
        drawBase();
        athletes.forEach((a) => {
            const x = (a.x / 100) * (canvas.width - 48) + 24;
            const y = (a.y / 100) * (canvas.height - 40) + 20;
            const color = a.zone === 'WATCH' ? '#ff8fa0' : a.zone === 'PUSH' ? '#ffd07a' : '#7cf4c4';

            ctx.fillStyle = color;
            ctx.beginPath();
            ctx.arc(x, y, 6, 0, Math.PI * 2);
            ctx.fill();

            ctx.fillStyle = '#e7f3ff';
            ctx.font = '700 11px Barlow';
            ctx.textAlign = 'center';
            ctx.fillText(a.id, x, y - 10);
        });
    }

    function renderRoster(athletes) {
        roster.innerHTML = athletes.map((a) => `
            <div class="athlete-item">
                <div class="athlete-name">${a.name} (${a.id})</div>
                <div class="athlete-meta">
                    <span>Speed ${a.speed} m/s</span>
                    <span>HR ${a.heart_rate} bpm</span>
                    <span>Load ${a.load}%</span>
                    <span>Zone ${a.zone}</span>
                    <span>Status ${a.status || 'NORMAL'}</span>
                    <span>Risk ${a.risk_score || 0}</span>
                    <span>Fall ${a.fall_detected ? 'YES' : 'NO'}</span>
                </div>
            </div>
        `).join('');
    }

    function renderEvents(events) {
        eventFeed.innerHTML = events.map((e) => `<div class="event-item">${e}</div>`).join('');
    }

    function renderMetrics(metrics) {
        metricSessions.textContent = `${metrics.active_sessions}`;
        metricGps.textContent = Number(metrics.gps_points).toLocaleString();
        metricRisk.textContent = `${metrics.risk_index || 0}`;
        metricGeofence.textContent = `${metrics.geofence_compliance}%`;
        metricCritical.textContent = `${metrics.critical_alerts || 0}`;
        metricWarning.textContent = `${metrics.warning_alerts || 0}`;
        metricHighHr.textContent = `${metrics.abnormal_hr_count || 0}`;
        metricSignal.textContent = `${metrics.device_signal_dbm || 0} dBm`;
        metricLatency.textContent = `${metrics.avg_latency_ms} ms`;
    }

    function syncButtons() {
        startBtn.disabled = runtime.tracking_active;
        pauseBtn.disabled = !runtime.tracking_active;
        stopBtn.disabled = !runtime.tracking_active;
        pauseBtn.textContent = runtime.paused ? 'Resume Session' : 'Pause Session';
        if (demoGpsBtn) {
            demoGpsBtn.textContent = demoMode ? 'Disable Demo GPS' : 'Use Demo GPS';
        }
    }

    function pushDemoLocation() {
        if (!runtime.tracking_active || runtime.paused) return;

        const latShift = (Math.random() - 0.5) * 0.00016;
        const lngShift = (Math.random() - 0.5) * 0.00016;
        demoPosition = {
            latitude: demoPosition.latitude + latShift,
            longitude: demoPosition.longitude + lngShift,
        };

        const speed = Number((1.8 + Math.random() * 3.6).toFixed(2));
        pendingLocations.push({
            latitude: demoPosition.latitude,
            longitude: demoPosition.longitude,
            accuracy: 6.0,
            altitude: null,
            speed,
            bearing: null,
            heart_rate: estimateHeartRate(speed),
            timestamp: new Date().toISOString(),
        });

        setTrackingStatus({ coords: demoPosition });
        setMessage(`Demo GPS active: ${pendingLocations.length} queued point(s).`, 'warn');
    }

    function startDemoMode() {
        if (!demoMode || demoTimer !== null || !runtime.tracking_active || runtime.paused) return;
        pushDemoLocation();
        demoTimer = setInterval(pushDemoLocation, 2200);
    }

    function stopDemoMode() {
        if (demoTimer !== null) {
            clearInterval(demoTimer);
            demoTimer = null;
        }
    }

    async function safeJson(response) {
        try {
            return await response.json();
        } catch (_err) {
            return {};
        }
    }

    async function updateSessionState(status) {
        if (!runtime.session_id) return;
        await fetch(`/api/sessions/${encodeURIComponent(runtime.session_id)}`, {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ status }),
        });
    }

    function estimateHeartRate(speedValue) {
        const speed = Number(speedValue || 0);
        const base = sport.toLowerCase() === 'athletics' ? 98 : 92;
        return Math.max(72, Math.min(196, Math.round(base + speed * 13)));
    }

    function startWatcher() {
        if (demoMode) return;
        if (!('geolocation' in navigator)) {
            setMessage('Browser geolocation is not available.', 'error');
            return;
        }
        if (watchId !== null) return;

        watchId = navigator.geolocation.watchPosition(
            (position) => {
                if (!runtime.tracking_active || runtime.paused) return;

                const payload = {
                    latitude: position.coords.latitude,
                    longitude: position.coords.longitude,
                    accuracy: position.coords.accuracy,
                    altitude: position.coords.altitude,
                    speed: position.coords.speed,
                    bearing: position.coords.heading,
                    heart_rate: estimateHeartRate(position.coords.speed),
                    timestamp: new Date(position.timestamp || Date.now()).toISOString(),
                };

                pendingLocations.push(payload);
                setTrackingStatus(position);
                setMessage(`Tracking ${pendingLocations.length} unsent point(s)...`, 'ok');
            },
            (error) => {
                const messageMap = {
                    1: 'Location permission denied. Allow location in the browser.',
                    2: 'Location unavailable. Check GPS and internet.',
                    3: 'Location timeout. Move to open sky and retry.',
                };
                const baseMessage = messageMap[error.code] || 'Location error while tracking.';
                if (!demoMode) {
                    setMessage(`${baseMessage} You can click Use Demo GPS to test tracking.`, 'warn');
                } else {
                    setMessage('Real GPS unavailable. Demo GPS mode is running.', 'warn');
                }
            },
            {
                enableHighAccuracy: true,
                timeout: 12000,
                maximumAge: 0,
            }
        );
    }

    function stopWatcher() {
        if (watchId !== null && 'geolocation' in navigator) {
            navigator.geolocation.clearWatch(watchId);
            watchId = null;
        }
    }

    async function flushTelemetry() {
        if (!runtime.session_id || pendingLocations.length === 0 || sendingTelemetry || runtime.paused) return;
        sendingTelemetry = true;

        const batch = pendingLocations.slice(0, 25);
        try {
            const res = await fetch('/api/telemetry', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    session_id: runtime.session_id,
                    locations: batch,
                }),
            });

            const data = await safeJson(res);
            if (!res.ok) {
                setMessage(data.error || 'Failed to upload telemetry.', 'warn');
                return;
            }

            pendingLocations.splice(0, batch.length);
            setMessage(`Uploaded ${data.processed || 0} point(s).`, 'ok');
        } catch (_err) {
            setMessage('Network issue: telemetry will retry automatically.', 'warn');
        } finally {
            sendingTelemetry = false;
        }
    }

    function startFlushTimer() {
        if (flushTimer !== null) return;
        flushTimer = setInterval(flushTelemetry, 2500);
    }

    function stopFlushTimer() {
        if (flushTimer !== null) {
            clearInterval(flushTimer);
            flushTimer = null;
        }
    }

    async function createTrackingSession() {
        const athleteId = (athleteIdInput && athleteIdInput.value.trim()) || defaultAthleteId();
        const athleteName = (athleteNameInput && athleteNameInput.value.trim()) || athleteId;
        const coachId = coachIdInput ? coachIdInput.value.trim() : '';
        const coachName = coachNameInput ? coachNameInput.value.trim() : '';
        const deviceId = (deviceIdInput && deviceIdInput.value.trim()) || defaultDeviceId();

        if (athleteIdInput && !athleteIdInput.value.trim()) athleteIdInput.value = athleteId;
        if (athleteNameInput && !athleteNameInput.value.trim()) athleteNameInput.value = athleteName;
        if (deviceIdInput && !deviceIdInput.value.trim()) deviceIdInput.value = deviceId;

        const res = await fetch('/api/sessions', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                user_id: athleteId,
                athlete_name: athleteName,
                coach_id: coachId,
                coach_name: coachName,
                device_id: deviceId,
                activity_type: sport.toLowerCase(),
            }),
        });

        const data = await safeJson(res);
        if (!res.ok || !data.session_id) {
            throw new Error(data.error || 'Could not create session.');
        }

        runtime.session_id = data.session_id;
        return data.session_id;
    }

    async function startSession() {
        if (runtime.tracking_active) return;
        try {
            await createTrackingSession();
            runtime.tracking_active = true;
            runtime.paused = false;
            if (demoMode) {
                startDemoMode();
            } else {
                startWatcher();
            }
            startFlushTimer();
            setTrackingStatus(null);
            setMessage(demoMode ? 'Session started with Demo GPS mode.' : 'Session started. Move to begin GPS capture.', demoMode ? 'warn' : 'ok');
        } catch (err) {
            setMessage(err.message || 'Unable to start session.', 'error');
        }
        syncButtons();
    }

    async function pauseOrResume() {
        if (!runtime.tracking_active || !runtime.session_id) return;
        try {
            if (runtime.paused) {
                runtime.paused = false;
                await updateSessionState('active');
                if (demoMode) {
                    startDemoMode();
                    setMessage('Session resumed with Demo GPS mode.', 'warn');
                } else {
                    startWatcher();
                    setMessage('Session resumed.', 'ok');
                }
            } else {
                runtime.paused = true;
                await flushTelemetry();
                await updateSessionState('paused');
                stopWatcher();
                stopDemoMode();
                setMessage('Session paused.', 'warn');
            }
        } catch (_err) {
            setMessage('Could not update pause state.', 'error');
        }
        syncButtons();
    }

    async function stopSession() {
        if (!runtime.tracking_active || !runtime.session_id) return;

        stopWatcher();
        stopDemoMode();
        stopFlushTimer();
        runtime.paused = false;
        await flushTelemetry();

        try {
            await updateSessionState('completed');
            setMessage('Session stopped and saved.', 'ok');
        } catch (_err) {
            setMessage('Stopped locally, but failed to close session on server.', 'warn');
        }

        runtime.tracking_active = false;
        runtime.session_id = null;
        pendingLocations.length = 0;
        syncButtons();
        setTrackingStatus(null);
    }

    async function pullMetrics() {
        const res = await fetch(`/api/presentation/metrics?sport=${encodeURIComponent(sport)}`);
        const data = await res.json();
        renderMetrics(data.metrics || {});
        renderRoster(data.athletes || []);
        renderEvents(data.events || []);
        drawAthletes(data.athletes || []);
        syncButtons();
    }

    startBtn.addEventListener('click', async () => {
        await startSession();
        await pullMetrics();
    });

    pauseBtn.addEventListener('click', async () => {
        if (!runtime.tracking_active) return;
        await pauseOrResume();
        await pullMetrics();
    });

    stopBtn.addEventListener('click', async () => {
        if (!runtime.tracking_active) return;
        await stopSession();
        await pullMetrics();
    });

    if (demoGpsBtn) {
        demoGpsBtn.addEventListener('click', () => {
            demoMode = !demoMode;

            if (runtime.tracking_active) {
                if (demoMode) {
                    stopWatcher();
                    startDemoMode();
                    setMessage('Demo GPS enabled for this session.', 'warn');
                } else {
                    stopDemoMode();
                    startWatcher();
                    setMessage('Demo GPS disabled. Switched back to real GPS.', 'ok');
                }
            } else {
                setMessage(demoMode ? 'Demo GPS armed. Start session to begin simulated tracking.' : 'Demo GPS disabled.', demoMode ? 'warn' : 'ok');
            }

            syncButtons();
        });
    }

    if (deviceIdInput && !deviceIdInput.value.trim()) {
        deviceIdInput.value = defaultDeviceId();
    }
    if (athleteIdInput && !athleteIdInput.value.trim()) {
        athleteIdInput.value = defaultAthleteId();
    }

    runSplash();
    drawBase();
    pullMetrics();
    setInterval(pullMetrics, 1200);

    window.addEventListener('beforeunload', () => {
        stopWatcher();
        stopDemoMode();
        stopFlushTimer();
    });
})();
