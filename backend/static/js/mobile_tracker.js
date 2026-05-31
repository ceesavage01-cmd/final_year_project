(function () {
    const athleteIdEl = document.getElementById('athlete-id');
    const athleteNameEl = document.getElementById('athlete-name');
    const sportEl = document.getElementById('sport-mode');
    const deviceIdEl = document.getElementById('device-id');
    const startBtn = document.getElementById('start-btn');
    const pauseBtn = document.getElementById('pause-btn');
    const stopBtn = document.getElementById('stop-btn');
    const demoBtn = document.getElementById('demo-btn');
    const copyLinkBtn = document.getElementById('copy-link-btn');
    const trackerQr = document.getElementById('tracker-qr');
    const trackerLink = document.getElementById('tracker-link');
    const connectNote = document.getElementById('connect-note');
    const trackerHelp = document.getElementById('tracker-help');

    const statusEl = document.getElementById('tracker-status');
    const sessionIdEl = document.getElementById('session-id');
    const lastLocationEl = document.getElementById('last-location');
    const queueSizeEl = document.getElementById('queue-size');

    let sessionId = null;
    let tracking = false;
    let paused = false;
    let watchId = null;
    let flushTimer = null;
    let demoTimer = null;
    let demoMode = false;
    let demoPos = { latitude: 5.6650, longitude: 6.1995 };
    let sending = false;
    const queue = [];

    function setStatus(message, type) {
        statusEl.textContent = message;
        statusEl.classList.remove('ok', 'warn', 'err');
        if (type) statusEl.classList.add(type);
    }

    function setDefaults() {
        if (!athleteIdEl.value) athleteIdEl.value = `mobile_${Math.floor(Date.now() / 1000)}`;
        if (!deviceIdEl.value) deviceIdEl.value = `mobile_web_${Math.floor(Math.random() * 10000)}`;
    }

    async function initShareControls() {
        let shareUrl = window.location.href;
        const isLocalhost = ['localhost', '127.0.0.1', '::1'].includes(window.location.hostname);

        if (isLocalhost) {
            try {
                const healthResp = await fetch('/api/health');
                const healthData = await healthResp.json();
                const addresses = Array.isArray(healthData.local_addresses) ? healthData.local_addresses : [];
                if (addresses.length > 0) {
                    shareUrl = `${window.location.protocol}//${addresses[0]}:${window.location.port || '5000'}/mobile/tracker`;
                }
            } catch (_err) {
                // Keep the localhost URL if the address lookup fails.
            }
        }

        if (trackerLink) trackerLink.textContent = shareUrl;
        if (trackerQr) {
            trackerQr.src = `https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=${encodeURIComponent(shareUrl)}`;
        }

        if (connectNote) {
            connectNote.textContent = isLocalhost
                ? 'This page is open on localhost. A real phone cannot reach 127.0.0.1. Use the LAN URL shown below or scan the QR from the phone.'
                : 'Open this exact link on the phone you want to track, or scan the QR code below.';
        }

        if (trackerHelp) {
            trackerHelp.textContent = isLocalhost
            ? 'If the phone cannot open this page, use the LAN URL shown above instead of localhost.'
                : 'The link is ready for direct phone access.';
        }
    }

    function updateView() {
        sessionIdEl.textContent = sessionId || 'None';
        queueSizeEl.textContent = String(queue.length);
        startBtn.disabled = tracking;
        pauseBtn.disabled = !tracking;
        stopBtn.disabled = !tracking;
        pauseBtn.textContent = paused ? 'Resume Tracking' : 'Pause Tracking';
        demoBtn.textContent = demoMode ? 'Disable Demo GPS' : 'Use Demo GPS';
    }

    function setLocation(lat, lng) {
        lastLocationEl.textContent = `${lat.toFixed(6)}, ${lng.toFixed(6)}`;
    }

    function pushPoint(point) {
        queue.push(point);
        updateView();
    }

    function estimateHeartRate(speed) {
        const base = sportEl.value.toLowerCase() === 'athletics' ? 98 : 92;
        return Math.max(72, Math.min(196, Math.round(base + (Number(speed || 0) * 13))));
    }

    async function flushQueue() {
        if (!tracking || paused || !sessionId || queue.length === 0 || sending) return;
        sending = true;

        const batch = queue.slice(0, 25);
        try {
            const res = await fetch('/api/telemetry', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ session_id: sessionId, locations: batch }),
            });
            const data = await res.json();
            if (!res.ok) {
                setStatus(data.error || 'Telemetry upload failed.', 'warn');
                return;
            }
            queue.splice(0, batch.length);
            setStatus(`Uploaded ${data.processed || 0} point(s).`, 'ok');
        } catch (_err) {
            setStatus('Network issue while uploading. Retrying...', 'warn');
        } finally {
            sending = false;
            updateView();
        }
    }

    function startFlush() {
        if (flushTimer !== null) return;
        flushTimer = setInterval(flushQueue, 2500);
    }

    function stopFlush() {
        if (flushTimer !== null) {
            clearInterval(flushTimer);
            flushTimer = null;
        }
    }

    function startDemo() {
        if (!demoMode || demoTimer !== null || !tracking || paused) return;
        demoTimer = setInterval(() => {
            const latShift = (Math.random() - 0.5) * 0.00016;
            const lngShift = (Math.random() - 0.5) * 0.00016;
            demoPos.latitude += latShift;
            demoPos.longitude += lngShift;
            const speed = Number((1.8 + Math.random() * 3.8).toFixed(2));
            pushPoint({
                latitude: demoPos.latitude,
                longitude: demoPos.longitude,
                accuracy: 6.0,
                speed,
                heart_rate: estimateHeartRate(speed),
                timestamp: new Date().toISOString(),
            });
            setLocation(demoPos.latitude, demoPos.longitude);
        }, 2200);
    }

    function stopDemo() {
        if (demoTimer !== null) {
            clearInterval(demoTimer);
            demoTimer = null;
        }
    }

    function startWatch() {
        if (demoMode || watchId !== null) return;
        if (!('geolocation' in navigator)) {
            setStatus('Geolocation unavailable. Use Demo GPS.', 'warn');
            return;
        }

        watchId = navigator.geolocation.watchPosition(
            (pos) => {
                if (!tracking || paused) return;
                const speed = pos.coords.speed || 0;
                pushPoint({
                    latitude: pos.coords.latitude,
                    longitude: pos.coords.longitude,
                    accuracy: pos.coords.accuracy,
                    altitude: pos.coords.altitude,
                    speed,
                    bearing: pos.coords.heading,
                    heart_rate: estimateHeartRate(speed),
                    timestamp: new Date(pos.timestamp || Date.now()).toISOString(),
                });
                setLocation(pos.coords.latitude, pos.coords.longitude);
                setStatus('Tracking live location.', 'ok');
            },
            () => {
                setStatus('Location permission blocked. Use Demo GPS.', 'warn');
            },
            { enableHighAccuracy: true, timeout: 12000, maximumAge: 0 }
        );
    }

    function stopWatch() {
        if (watchId !== null) {
            navigator.geolocation.clearWatch(watchId);
            watchId = null;
        }
    }

    async function setSessionState(status) {
        if (!sessionId) return;
        await fetch(`/api/sessions/${encodeURIComponent(sessionId)}`, {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ status }),
        });
    }

    async function startTracking() {
        if (tracking) return;
        setDefaults();

        const athleteId = athleteIdEl.value.trim();
        const athleteName = athleteNameEl.value.trim() || athleteId;
        const deviceId = deviceIdEl.value.trim();
        const sport = sportEl.value.toLowerCase();

        if (!athleteId || !deviceId) {
            setStatus('Athlete ID and Device ID are required.', 'err');
            return;
        }

        try {
            const res = await fetch('/api/sessions', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    user_id: athleteId,
                    athlete_name: athleteName,
                    device_id: deviceId,
                    activity_type: sport,
                }),
            });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Could not create session');

            sessionId = data.session_id;
            tracking = true;
            paused = false;
            if (demoMode) {
                startDemo();
                setStatus('Session started with Demo GPS.', 'warn');
            } else {
                startWatch();
                setStatus('Session started. Move with the phone.', 'ok');
            }
            startFlush();
            updateView();
        } catch (err) {
            setStatus(err.message || 'Failed to start session.', 'err');
        }
    }

    async function pauseResume() {
        if (!tracking || !sessionId) return;
        if (paused) {
            paused = false;
            await setSessionState('active');
            if (demoMode) startDemo();
            else startWatch();
            setStatus('Resumed.', demoMode ? 'warn' : 'ok');
        } else {
            paused = true;
            await flushQueue();
            await setSessionState('paused');
            stopWatch();
            stopDemo();
            setStatus('Paused.', 'warn');
        }
        updateView();
    }

    async function stopTrackingSession() {
        if (!tracking || !sessionId) return;
        stopWatch();
        stopDemo();
        stopFlush();
        paused = false;
        await flushQueue();
        await setSessionState('completed');
        tracking = false;
        setStatus('Session stopped and saved.', 'ok');
        sessionId = null;
        queue.length = 0;
        lastLocationEl.textContent = '--';
        updateView();
    }

    startBtn.addEventListener('click', startTracking);
    pauseBtn.addEventListener('click', pauseResume);
    stopBtn.addEventListener('click', stopTrackingSession);
    demoBtn.addEventListener('click', () => {
        demoMode = !demoMode;
        if (tracking) {
            if (demoMode) {
                stopWatch();
                startDemo();
                setStatus('Demo GPS enabled.', 'warn');
            } else {
                stopDemo();
                startWatch();
                setStatus('Demo GPS disabled.', 'ok');
            }
        }
        updateView();
    });

    if (copyLinkBtn) {
        copyLinkBtn.addEventListener('click', async () => {
            try {
                await navigator.clipboard.writeText(window.location.href);
                setStatus('Tracker link copied. Open it on the phone.', 'ok');
            } catch (_err) {
                setStatus('Copy failed. Use the link shown on the page.', 'warn');
            }
        });
    }

    window.addEventListener('beforeunload', () => {
        stopWatch();
        stopDemo();
        stopFlush();
    });

    setDefaults();
    initShareControls();
    updateView();
})();
