(function () {
    const splash = document.getElementById('splash');
    const splashMeter = document.getElementById('splash-meter');

    const cards = Array.from(document.querySelectorAll('.sport-card'));
    const readiness = document.getElementById('readiness');
    const simStatus = document.getElementById('sim-status');
    const heroDynamic = document.getElementById('hero-dynamic');
    const heroStage = document.getElementById('hero-stage');
    const heroMedia = document.querySelector('.hero-media');
    const heroVideo = document.querySelector('.hero-video');
    const heroOverlay = document.querySelector('.hero-overlay');
    const heroParticles = document.getElementById('hero-particles');
    const heroLayers = Array.from(document.querySelectorAll('[data-depth]'));
    const heroDots = Array.from(document.querySelectorAll('.hero-dot'));
    const runtimeState = document.getElementById('runtime-state');
    const runtimeSession = document.getElementById('runtime-session');
    const liveClock = document.getElementById('live-clock');
    const liveAlertBanner = document.getElementById('live-alert-banner');
    const liveAlertText = document.getElementById('live-alert-text');
    const bridgeState = document.getElementById('bridge-state');
    const bridgeLast = document.getElementById('bridge-last');
    const protocolStream = document.getElementById('protocol-stream');
    const presentationModeToggle = document.getElementById('presentation-mode-toggle');

    const gotoSports = document.getElementById('goto-sports');
    const activateSelection = document.getElementById('activate-selection');
    const gotoLive = document.getElementById('goto-live');
    const startTracking = document.getElementById('start-tracking');
    const pauseResume = document.getElementById('pause-resume');
    const stopTracking = document.getElementById('stop-tracking');
    const mobileQr = document.getElementById('mobile-qr');
    const mobileUrl = document.getElementById('mobile-url');
    const mobileUrlLink = document.getElementById('mobile-url-link');
    const openMobileTracker = document.getElementById('open-mobile-tracker');

    const mActive = document.getElementById('m-active');
    const mGps = document.getElementById('m-gps');
    const mSync = document.getElementById('m-sync');
    const mGeo = document.getElementById('m-geo');
    const mRisk = document.getElementById('m-risk');
    const mCritical = document.getElementById('m-critical');
    const mWarning = document.getElementById('m-warning');
    const mAbnormalHr = document.getElementById('m-abnormal-hr');
    const mSignal = document.getElementById('m-signal');
    const mLatency = document.getElementById('m-latency');
    const eventFeed = document.getElementById('event-feed');
    const chart = document.getElementById('confidence-chart');
    const chartCtx = chart ? chart.getContext('2d') : null;
    const arena = document.getElementById('arena');
    const arenaTrails = document.getElementById('arena-trails');
    const trailsCtx = arenaTrails ? arenaTrails.getContext('2d') : null;
    const athleteList = document.getElementById('athlete-list');

    let trackingActive = false;
    let paused = false;
    let selectedSport = sessionStorage.getItem('selectedSport') || 'Football';
    let presentationMode = sessionStorage.getItem('presentationMode') === '1';

    const athleteNodes = new Map();
    const athleteTrails = new Map();
    const protocolLog = [];

    const heroTitles = [
        'Real-Time Sports Intelligence',
        'Football. Athletics. Basketball.',
        'Track. Detect. Respond.',
        'Campus Sports Command',
    ];

    const heroSlides = [
        'https://images.unsplash.com/photo-1518091043644-c1d4457512c6?auto=format&fit=crop&w=2000&q=80',
        'https://images.unsplash.com/photo-1546519638-68e109498ffc?auto=format&fit=crop&w=2000&q=80',
        'https://images.unsplash.com/photo-1519861531473-9200262188bf?auto=format&fit=crop&w=2000&q=80',
        'https://images.unsplash.com/photo-1461896836934-ffe607ba8211?auto=format&fit=crop&w=2000&q=80',
    ];

    let heroSlideIndex = 0;
    let heroSlideTimer = null;

    function runSplash() {
        if (!splash || !splashMeter) return;

        const key = 'landingSplashSeen_v3';
        if (sessionStorage.getItem(key) === '1') {
            splash.classList.add('hidden');
            splash.style.display = 'none';
            return;
        }

        let value = 0;
        const timer = setInterval(() => {
            value = Math.min(100, value + Math.floor(Math.random() * 18) + 7);
            splashMeter.textContent = `${value}%`;
            if (value >= 100) clearInterval(timer);
        }, 35);

        setTimeout(() => {
            splash.classList.add('hidden');
            sessionStorage.setItem(key, '1');
            setTimeout(() => {
                splash.style.display = 'none';
            }, 380);
        }, 950);
    }

    function setLandingTopbarState() {
        if (!document.body) return;
        document.body.classList.toggle('scrolled', window.scrollY > 20);
    }

    function setPresentationMode(enabled) {
        presentationMode = Boolean(enabled);
        document.body.classList.toggle('presentation-mode', presentationMode);
        sessionStorage.setItem('presentationMode', presentationMode ? '1' : '0');
        if (presentationModeToggle) {
            presentationModeToggle.textContent = presentationMode ? 'Presentation: On' : 'Presentation: Off';
            presentationModeToggle.setAttribute('aria-pressed', presentationMode ? 'true' : 'false');
        }
    }

    function initLiveClock() {
        if (!liveClock) return;
        const tick = () => {
            liveClock.textContent = new Date().toLocaleTimeString();
        };
        tick();
        setInterval(tick, 1000);
    }

    function scrollToId(id) {
        const target = document.getElementById(id);
        if (!target) return;
        target.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }

    function initMobileLinkPanel() {
        const trackerUrl = `${window.location.origin}/mobile/tracker`;
        if (mobileUrl) mobileUrl.textContent = trackerUrl;
        if (mobileUrlLink) mobileUrlLink.href = trackerUrl;
        if (openMobileTracker) openMobileTracker.href = trackerUrl;
        if (mobileQr) {
            const qrUrl = `https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=${encodeURIComponent(trackerUrl)}`;
            mobileQr.src = qrUrl;
        }
    }

    function renderHeroSlide(index) {
        if (!heroMedia) return;
        heroSlideIndex = (index + heroSlides.length) % heroSlides.length;
        heroMedia.style.backgroundImage = `linear-gradient(rgba(8, 18, 36, 0.56), rgba(8, 18, 36, 0.62)), url('${heroSlides[heroSlideIndex]}')`;
        heroDots.forEach((dot, i) => dot.classList.toggle('active', i === heroSlideIndex));
        if (heroDynamic) {
            heroDynamic.textContent = heroTitles[heroSlideIndex];
        }
    }

    function initHeroSlides() {
        if (!heroSlides.length) return;
        renderHeroSlide(0);

        heroDots.forEach((dot) => {
            dot.addEventListener('click', () => {
                const target = Number(dot.dataset.heroSlide || 0);
                renderHeroSlide(target);
            });
        });

        heroSlideTimer = setInterval(() => {
            renderHeroSlide(heroSlideIndex + 1);
        }, 5600);
    }

    function initHeroVideo() {
        if (!heroVideo || !heroStage) return;

        const markReady = () => {
            heroStage.classList.remove('video-failed');
            heroStage.classList.add('video-ready');
        };

        const markFallback = () => {
            heroStage.classList.add('video-failed');
        };

        heroVideo.addEventListener('canplay', markReady, { once: true });
        heroVideo.addEventListener('playing', markReady);
        heroVideo.addEventListener('error', markFallback);

        const playAttempt = heroVideo.play();
        if (playAttempt && typeof playAttempt.catch === 'function') {
            playAttempt.catch(() => {
                markFallback();
            });
        }

        window.setTimeout(() => {
            if (heroVideo.readyState < 2) {
                markFallback();
            }
        }, 2200);
    }

    function initRevealAnimations() {
        const reveals = document.querySelectorAll('.reveal');
        if (!reveals.length || !('IntersectionObserver' in window)) {
            reveals.forEach((el) => el.classList.add('in-view'));
            return;
        }

        const observer = new IntersectionObserver((entries) => {
            entries.forEach((entry) => {
                if (entry.isIntersecting) {
                    entry.target.classList.add('in-view');
                    observer.unobserve(entry.target);
                }
            });
        }, { threshold: 0.16 });

        reveals.forEach((el) => observer.observe(el));
    }

    function initParallax() {
        if (!heroStage) return;

        const lerp = (from, to, amount) => from + (to - from) * amount;
        let mx = 0;
        let my = 0;
        let tx = 0;
        let ty = 0;

        heroStage.addEventListener('pointermove', (event) => {
            const rect = heroStage.getBoundingClientRect();
            const px = (event.clientX - rect.left) / rect.width - 0.5;
            const py = (event.clientY - rect.top) / rect.height - 0.5;
            tx = px;
            ty = py;
        });

        function frame() {
            mx = lerp(mx, tx, 0.08);
            my = lerp(my, ty, 0.08);

            heroLayers.forEach((layer) => {
                const depth = Number(layer.dataset.depth || 0.1);
                const x = mx * depth * 68;
                const y = my * depth * 42;
                layer.style.transform = `translate3d(${x}px, ${y}px, 0)`;
            });

            requestAnimationFrame(frame);
        }

        frame();

        const onScroll = () => {
            const shift = Math.min(80, window.scrollY * 0.12);
            if (heroMedia) heroMedia.style.transform = `scale(1.06) translate3d(0, ${shift * 0.22}px, 0)`;
            if (heroOverlay) heroOverlay.style.transform = `translate3d(0, ${shift * 0.1}px, 0)`;
            if (heroVideo) heroVideo.style.transform = `scale(1.05) translate3d(0, ${shift * 0.18}px, 0)`;
        };

        window.addEventListener('scroll', onScroll, { passive: true });
        onScroll();
    }

    function initInteractiveHero() {
        if (!heroParticles || !heroStage) return;

        const ctx = heroParticles.getContext('2d');
        let w = 0;
        let h = 0;
        let pointerX = 0;
        let pointerY = 0;

        const orbs = Array.from({ length: 26 }).map(() => ({
            x: Math.random(),
            y: Math.random(),
            radius: 1.6 + Math.random() * 4.8,
            alpha: 0.12 + Math.random() * 0.3,
            driftX: (Math.random() - 0.5) * 0.0012,
            driftY: 0.0004 + Math.random() * 0.001,
            tint: Math.random() > 0.5 ? '112,214,255' : '135,166,255',
        }));

        function resize() {
            w = Math.max(10, Math.floor(heroStage.clientWidth));
            h = Math.max(10, Math.floor(heroStage.clientHeight));
            heroParticles.width = w;
            heroParticles.height = h;
        }

        function draw() {
            ctx.clearRect(0, 0, w, h);

            orbs.forEach((orb) => {
                orb.x += orb.driftX;
                orb.y += orb.driftY;

                if (orb.x < -0.1) orb.x = 1.1;
                if (orb.x > 1.1) orb.x = -0.1;
                if (orb.y > 1.15) {
                    orb.y = -0.15;
                    orb.x = Math.random();
                }

                const ox = orb.x * w;
                const oy = orb.y * h;
                const glow = ctx.createRadialGradient(ox, oy, 0, ox, oy, orb.radius * 6.5);
                glow.addColorStop(0, `rgba(${orb.tint},${orb.alpha})`);
                glow.addColorStop(1, `rgba(${orb.tint},0)`);

                ctx.fillStyle = glow;
                ctx.beginPath();
                ctx.arc(ox, oy, orb.radius * 6.5, 0, Math.PI * 2);
                ctx.fill();
            });

            if (pointerX > 0 && pointerY > 0) {
                const radial = ctx.createRadialGradient(pointerX, pointerY, 0, pointerX, pointerY, 140);
                radial.addColorStop(0, 'rgba(121,205,255,0.24)');
                radial.addColorStop(1, 'rgba(121,205,255,0)');
                ctx.fillStyle = radial;
                ctx.fillRect(pointerX - 150, pointerY - 150, 300, 300);
            }

            requestAnimationFrame(draw);
        }

        heroStage.addEventListener('pointermove', (e) => {
            const rect = heroStage.getBoundingClientRect();
            pointerX = e.clientX - rect.left;
            pointerY = e.clientY - rect.top;
        });

        window.addEventListener('resize', resize);
        resize();
        draw();
    }

    function pushProtocolPacket(payload) {
        if (!protocolStream || !bridgeLast) return;

        const stamp = new Date();
        const stampText = stamp.toLocaleTimeString();
        const line = `[${stampText}] ${payload}`;
        protocolLog.unshift(line);
        if (protocolLog.length > 8) protocolLog.length = 8;

        protocolStream.innerHTML = protocolLog
            .map((packet) => `<li>${packet}</li>`)
            .join('');
        bridgeLast.textContent = stampText;
    }

    function deriveSeverityClass(status) {
        const normalized = String(status || 'NORMAL').toUpperCase();
        if (normalized === 'CRITICAL') return 'critical';
        if (normalized === 'WARNING') return 'warning';
        return 'normal';
    }

    function renderEvents(events) {
        if (!eventFeed) return;

        eventFeed.innerHTML = (events || []).slice(0, 8)
            .map((event) => `<li>${event}</li>`)
            .join('');
    }

    function renderChart(series) {
        if (!chart || !chartCtx) return;

        const values = Array.isArray(series) && series.length ? series.slice(-24) : [50, 52, 49, 54, 56, 58, 62];
        const dpr = window.devicePixelRatio || 1;
        const width = chart.clientWidth || 900;
        const height = 230;

        chart.width = Math.floor(width * dpr);
        chart.height = Math.floor(height * dpr);
        chartCtx.setTransform(dpr, 0, 0, dpr, 0, 0);

        chartCtx.clearRect(0, 0, width, height);

        chartCtx.strokeStyle = 'rgba(123,190,255,0.14)';
        chartCtx.lineWidth = 1;
        for (let y = 24; y < height; y += 32) {
            chartCtx.beginPath();
            chartCtx.moveTo(0, y);
            chartCtx.lineTo(width, y);
            chartCtx.stroke();
        }

        const min = Math.min(...values) - 3;
        const max = Math.max(...values) + 3;
        const span = Math.max(1, max - min);
        const stepX = width / Math.max(1, values.length - 1);

        chartCtx.beginPath();
        values.forEach((v, i) => {
            const x = stepX * i;
            const y = ((max - v) / span) * (height - 30) + 15;
            if (i === 0) chartCtx.moveTo(x, y);
            else chartCtx.lineTo(x, y);
        });

        chartCtx.strokeStyle = '#76d8ff';
        chartCtx.lineWidth = 2;
        chartCtx.stroke();

        chartCtx.lineTo(width, height - 12);
        chartCtx.lineTo(0, height - 12);
        chartCtx.closePath();
        const fill = chartCtx.createLinearGradient(0, 0, 0, height);
        fill.addColorStop(0, 'rgba(118,216,255,0.25)');
        fill.addColorStop(1, 'rgba(118,216,255,0.02)');
        chartCtx.fillStyle = fill;
        chartCtx.fill();
    }

    function resizeArena() {
        if (!arena || !arenaTrails) return;
        const width = Math.floor(arena.clientWidth);
        const height = Math.floor(arena.clientHeight);
        arenaTrails.width = Math.max(width, 10);
        arenaTrails.height = Math.max(height, 10);
    }

    function renderAthletes(athletes) {
        if (!arena || !athleteList || !trailsCtx || !arenaTrails) return;

        trailsCtx.clearRect(0, 0, arenaTrails.width, arenaTrails.height);
        athleteList.innerHTML = '';

        const seen = new Set();

        athletes.forEach((athlete) => {
            seen.add(athlete.id);

            if (!athleteNodes.has(athlete.id)) {
                const node = document.createElement('div');
                node.className = 'arena-athlete';
                node.dataset.id = athlete.id;
                arena.appendChild(node);
                athleteNodes.set(athlete.id, node);
            }

            const node = athleteNodes.get(athlete.id);
            node.classList.remove('safe', 'push', 'watch');
            node.classList.add((athlete.zone || 'safe').toLowerCase());
            node.style.left = `${athlete.x}%`;
            node.style.top = `${athlete.y}%`;

            const px = (athlete.x / 100) * arenaTrails.width;
            const py = (athlete.y / 100) * arenaTrails.height;

            if (!athleteTrails.has(athlete.id)) athleteTrails.set(athlete.id, []);
            const trail = athleteTrails.get(athlete.id);
            trail.push({ x: px, y: py, zone: (athlete.zone || 'SAFE').toUpperCase() });
            if (trail.length > 10) trail.shift();

            trail.forEach((point, i) => {
                const alpha = (i + 1) / trail.length;
                trailsCtx.beginPath();
                trailsCtx.fillStyle = point.zone === 'WATCH'
                    ? `rgba(241,106,136,${alpha * 0.85})`
                    : point.zone === 'PUSH'
                        ? `rgba(246,186,104,${alpha * 0.82})`
                        : `rgba(114,231,188,${alpha * 0.85})`;
                trailsCtx.arc(point.x, point.y, 2 + alpha * 2.4, 0, Math.PI * 2);
                trailsCtx.fill();
            });

            const item = document.createElement('div');
            item.className = 'athlete-item';
            const severityClass = deriveSeverityClass(athlete.status);
            item.innerHTML = `
                <div class="athlete-name">${athlete.name} (${athlete.id})</div>
                <div class="athlete-meta">
                    <span>Speed ${athlete.speed} m/s</span>
                    <span>HR ${athlete.heart_rate} bpm</span>
                    <span>Load ${athlete.load}%</span>
                    <span>Zone ${athlete.zone}</span>
                    <span class="status-badge ${severityClass}">${athlete.status || 'NORMAL'}</span>
                    <span>Risk ${athlete.risk_score || 0}</span>
                </div>
            `;
            athleteList.appendChild(item);
        });

        Array.from(athleteNodes.keys()).forEach((id) => {
            if (!seen.has(id)) {
                const node = athleteNodes.get(id);
                if (node) node.remove();
                athleteNodes.delete(id);
                athleteTrails.delete(id);
            }
        });
    }

    function setRuntimeState(runtime) {
        trackingActive = Boolean(runtime && runtime.tracking_active);
        paused = Boolean(runtime && runtime.paused);
        const sessionId = runtime && runtime.session_id ? runtime.session_id : null;

        if (!trackingActive) {
            runtimeState.textContent = 'Ready';
            runtimeSession.textContent = 'Session: None';
            simStatus.textContent = 'IDLE';
        } else if (paused) {
            runtimeState.textContent = `${selectedSport}: Paused`;
            runtimeSession.textContent = `Session: ${sessionId}`;
            simStatus.textContent = 'PAUSED';
        } else {
            runtimeState.textContent = `${selectedSport}: Live`;
            runtimeSession.textContent = `Session: ${sessionId}`;
            simStatus.textContent = 'RUNNING';
        }

        pauseResume.textContent = paused ? 'Resume' : 'Pause';
        pauseResume.disabled = !trackingActive;
        stopTracking.disabled = !trackingActive;
        startTracking.disabled = trackingActive;
    }

    function setSportMode(sport, fromUser) {
        selectedSport = sport;
        sessionStorage.setItem('selectedSport', sport);
        cards.forEach((card) => card.classList.toggle('active', card.dataset.sport === sport));
        readiness.textContent = fromUser
            ? `Ready: ${sport}`
            : `Live: ${sport}`;
    }

    function setCriticalBanner(metrics, sport) {
        if (!liveAlertBanner || !liveAlertText) return;

        const critical = Number(metrics && metrics.critical_alerts ? metrics.critical_alerts : 0);
        if (critical > 0) {
            liveAlertBanner.hidden = false;
            liveAlertText.textContent = `${sport}: ${critical} critical alert(s) detected. Immediate operator review required.`;
            if (bridgeState) bridgeState.textContent = 'ALERT';
            return;
        }

        liveAlertBanner.hidden = true;
        if (bridgeState) bridgeState.textContent = 'CONNECTED';
    }

    function getSportPath(sport) {
        const normalized = String(sport || '').toLowerCase();
        if (normalized === 'athletics') return '/sport/athletics';
        if (normalized === 'basketball') return '/sport/basketball';
        return '/sport/football';
    }

    async function sendControl(action) {
        const response = await fetch('/api/presentation/control', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ action, sport: selectedSport }),
        });
        const data = await response.json();
        if (!response.ok) throw new Error(data.error || 'Operation failed');
        setRuntimeState(data.runtime || null);
        return data;
    }

    function animateNumber(node, end, duration = 400) {
        if (!node) return;
        const startText = node.textContent;
        const start = parseInt(startText) || 0;
        const endNum = parseInt(end) || end;
        
        if (typeof end === 'string' && isNaN(endNum)) {
            node.textContent = end;
            node.classList.remove('metric-updating');
            return;
        }
        
        const startTime = Date.now();
        node.classList.add('metric-updating');
        
        const step = () => {
            const elapsed = Date.now() - startTime;
            const progress = Math.min(elapsed / duration, 1);
            const easeProgress = progress < 0.5 ? 2 * progress * progress : -1 + (4 - 2 * progress) * progress;
            const current = Math.round(start + (endNum - start) * easeProgress);
            node.textContent = current.toLocaleString();
            
            if (progress < 1) requestAnimationFrame(step);
            else {
                node.textContent = end;
                node.classList.remove('metric-updating');
            }
        };
        
        requestAnimationFrame(step);
    }

    function setMetricText(node, value) {
        if (!node) return;
        const endValue = typeof value === 'string' ? parseInt(value) : value;
        
        if (!isNaN(endValue)) {
            animateNumber(node, value, 380);
        } else {
            node.textContent = value;
        }
        
        node.animate(
            [
                { transform: 'translateY(4px)', opacity: 0.5 },
                { transform: 'translateY(0)', opacity: 1 },
            ],
            { duration: 380, easing: 'ease-out' }
        );
    }

    async function pullMetrics() {
        try {
            const res = await fetch(`/api/presentation/metrics?sport=${encodeURIComponent(selectedSport)}`);
            const data = await res.json();
            if (!data.metrics) return;

            setMetricText(mActive, `${data.metrics.active_sessions}`);
            setMetricText(mGps, Number(data.metrics.gps_points).toLocaleString());
            setMetricText(mSync, `${data.metrics.sync_success}%`);
            setMetricText(mGeo, `${data.metrics.geofence_compliance}%`);
            setMetricText(mRisk, `${data.metrics.risk_index}`);
            setMetricText(mCritical, `${data.metrics.critical_alerts}`);
            setMetricText(mWarning, `${data.metrics.warning_alerts}`);
            setMetricText(mAbnormalHr, `${data.metrics.abnormal_hr_count}`);
            setMetricText(mSignal, `${data.metrics.device_signal_dbm} dBm`);
            setMetricText(mLatency, `${data.metrics.avg_latency_ms} ms`);

            const topAthlete = (data.athletes || [])[0];
            if (topAthlete) {
                pushProtocolPacket(`heartrate:${topAthlete.heart_rate}`);
                pushProtocolPacket(`location:${topAthlete.x.toFixed(2)},${topAthlete.y.toFixed(2)}`);
            }
            pushProtocolPacket(`status:${data.metrics.device_signal_dbm},${selectedSport.toLowerCase()}-bridge`);
            pushProtocolPacket(`risk:${data.metrics.risk_index}|critical:${data.metrics.critical_alerts}|warning:${data.metrics.warning_alerts}`);
            if (Number(data.metrics.critical_alerts || 0) > 0) {
                pushProtocolPacket(`fall:detected|count=${data.metrics.critical_alerts}`);
            }

            renderEvents(data.events || []);
            renderChart(data.series || []);
            renderAthletes(data.athletes || []);
            setCriticalBanner(data.metrics || {}, data.sport_mode || selectedSport);
            setSportMode(data.sport_mode || selectedSport, false);
            setRuntimeState(data.runtime || null);
        } catch (_err) {
            simStatus.textContent = 'DEGRADED';
            runtimeState.textContent = 'Reconnecting';
        }
    }

    cards.forEach((card) => {
        card.addEventListener('click', () => {
            setSportMode(card.dataset.sport, true);
            pullMetrics();
        });
    });

    if (gotoSports) gotoSports.addEventListener('click', () => scrollToId('sports'));
    if (gotoLive) gotoLive.addEventListener('click', () => scrollToId('live'));
    if (presentationModeToggle) {
        presentationModeToggle.addEventListener('click', () => {
            setPresentationMode(!presentationMode);
        });
    }

    activateSelection.addEventListener('click', async () => {
        window.location.href = getSportPath(selectedSport);
    });

    startTracking.addEventListener('click', async () => {
        window.location.href = getSportPath(selectedSport);
    });

    pauseResume.addEventListener('click', async () => {
        if (!trackingActive) return;
        try {
            await sendControl(paused ? 'resume' : 'pause');
            pullMetrics();
        } catch (err) {
            runtimeState.textContent = err.message;
        }
    });

    stopTracking.addEventListener('click', async () => {
        if (!trackingActive) return;
        try {
            await sendControl('stop');
            pullMetrics();
        } catch (err) {
            runtimeState.textContent = err.message;
        }
    });

    runSplash();
    initHeroVideo();
    initInteractiveHero();
    initHeroSlides();
    initLiveClock();
    initRevealAnimations();
    initParallax();
    initMobileLinkPanel();
    resizeArena();
    setLandingTopbarState();
    setPresentationMode(presentationMode);
    setSportMode(selectedSport, true);
    pullMetrics();

    window.addEventListener('scroll', setLandingTopbarState, { passive: true });
    window.addEventListener('resize', () => {
        resizeArena();
        renderChart([]);
    });

    setInterval(pullMetrics, 1200);

    window.addEventListener('beforeunload', () => {
        if (heroSlideTimer) clearInterval(heroSlideTimer);
    });
})();
