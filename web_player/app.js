(function () {
  var STORAGE_URL = 'vinecast_m3u_url';
  var STORAGE_NAME = 'vinecast_m3u_name';
  var STORAGE_CACHE = 'vinecast_m3u_cache';
  var STORAGE_SOURCES = 'vinecast_sources';
  var STORAGE_FAVS = 'vinecast_favs';

  var channels = [];
  var activeGroup = 'Tümü';
  var activeUrl = null;
  var hls = null;
  var showFavsOnly = false;
  var searchTerm = '';

  var video = document.getElementById('video');
  var channelsEl = document.getElementById('channels');
  var groupsEl = document.getElementById('groups');
  var countEl = document.getElementById('count');
  var nowName = document.getElementById('now-name');
  var nowGroup = document.getElementById('now-group');
  var playerEmpty = document.getElementById('player-empty');
  var subtitle = document.getElementById('subtitle');

  var modal = document.getElementById('modal');
  var urlInput = document.getElementById('url-input');
  var nameInput = document.getElementById('name-input');
  var msgEl = document.getElementById('msg');
  var qrEl = document.getElementById('qrcode');
  var sourcesListEl = document.getElementById('sources-list');
  var searchEl = document.getElementById('search');

  var demo = [
    { name: 'TRT 1', url: 'https://tv-trt1.medya.trt.com.tr/master.m3u8', logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/8/85/TRT_1_logo_%282021-%29.svg/512px-TRT_1_logo_%282021-%29.svg.png', group: 'Ulusal' },
    { name: 'TRT Haber', url: 'https://tv-trthaber.medya.trt.com.tr/master.m3u8', logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/7/72/TRT_Haber_Eyl%C3%BCl_2020_Logo.svg/512px-TRT_Haber_Eyl%C3%BCl_2020_Logo.svg.png', group: 'Haber' },
    { name: 'TRT Spor', url: 'https://tv-trtspor1.medya.trt.com.tr/master.m3u8', logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/92/TRT_Spor_logo_%282022%29.svg/512px-TRT_Spor_logo_%282022%29.svg.png', group: 'Spor' },
    { name: 'TRT Çocuk', url: 'https://tv-trtcocuk.medya.trt.com.tr/master.m3u8', logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/1a/TRT_%C3%87ocuk_logo_%282021%29.svg/512px-TRT_%C3%87ocuk_logo_%282021%29.svg.png', group: 'Çocuk' }
  ];

  function $(id) { return document.getElementById(id); }
  function esc(s) { return String(s || '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;'); }
  function getStored(key) { try { return localStorage.getItem(key); } catch (e) { return null; } }
  function setStored(key, val) { try { localStorage.setItem(key, val); } catch (e) {} }
  function getJSON(key, fallback) { try { var v = JSON.parse(localStorage.getItem(key)); return v == null ? fallback : v; } catch (e) { return fallback; } }
  function setJSON(key, val) { try { localStorage.setItem(key, JSON.stringify(val)); } catch (e) {} }

  function getSources() { var a = getJSON(STORAGE_SOURCES, []); return Array.isArray(a) ? a : []; }
  function saveSources(list) { setJSON(STORAGE_SOURCES, list); }
  function upsertSource(name, url) {
    var list = getSources();
    var found = false;
    for (var i = 0; i < list.length; i++) { if (list[i].url === url) { list[i].name = name; found = true; } }
    if (!found) list.unshift({ name: name, url: url, ts: Date.now() });
    saveSources(list);
  }
  function removeSource(url) {
    var list = getSources().filter(function (s) { return s.url !== url; });
    saveSources(list);
  }

  function getFavs() { var a = getJSON(STORAGE_FAVS, []); return Array.isArray(a) ? a : []; }
  function isFav(url) { return getFavs().indexOf(url) !== -1; }
  function toggleFav(url) {
    var f = getFavs();
    var i = f.indexOf(url);
    if (i === -1) f.push(url); else f.splice(i, 1);
    setJSON(STORAGE_FAVS, f);
  }

  function parseM3U(text) {
    var lines = String(text || '').split(/\r?\n/);
    var out = [];
    var name = null, logo = null, group = 'Genel';
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim();
      if (!line) continue;
      if (line.indexOf('#EXTINF') === 0) {
        name = attr(line, 'tvg-name') || line.split(',').pop().trim() || 'Kanal';
        logo = attr(line, 'tvg-logo');
        group = attr(line, 'group-title') || 'Genel';
      } else if (line.charAt(0) === '#') {
        continue;
      } else {
        var low = line.toLowerCase();
        if (low.indexOf('http://') === 0 || low.indexOf('https://') === 0 || low.indexOf('rtsp://') === 0) {
          out.push({ name: name || ('Kanal ' + (out.length + 1)), url: line, logo: logo || '', group: group || 'Genel' });
          name = null; logo = null; group = 'Genel';
        }
      }
    }
    return out;
  }

  function attr(line, key) {
    var re = new RegExp(key + '="([^"]*)"', 'i');
    var m = line.match(re);
    return m ? m[1].trim() : null;
  }

  function groupsFrom(list) {
    var map = {};
    for (var i = 0; i < list.length; i++) {
      var g = (list[i].group || 'Genel').trim();
      if (g) map[g] = true;
    }
    var keys = Object.keys(map).sort();
    keys.unshift('Tümü');
    if (getFavs().length > 0) keys.splice(1, 0, 'Favoriler');
    return keys;
  }

  function visibleChannels() {
    var out = [];
    for (var i = 0; i < channels.length; i++) {
      var c = channels[i];
      if (showFavsOnly && !isFav(c.url)) continue;
      if (activeGroup !== 'Tümü' && activeGroup !== 'Favoriler' && c.group !== activeGroup) continue;
      if (activeGroup === 'Favoriler' && !isFav(c.url)) continue;
      if (searchTerm && c.name.toLowerCase().indexOf(searchTerm) === -1) continue;
      out.push(c);
    }
    return out;
  }

  function renderGroups() {
    var gs = groupsFrom(channels);
    if (gs.indexOf(activeGroup) === -1) activeGroup = 'Tümü';
    var html = '';
    for (var i = 0; i < gs.length; i++) {
      var g = gs[i];
      html += '<button class="group-btn' + (g === activeGroup ? ' active' : '') + '" data-group="' + esc(g) + '" tabindex="0">' + esc(g) + '</button>';
    }
    groupsEl.innerHTML = html;
    var btns = groupsEl.querySelectorAll('.group-btn');
    for (var j = 0; j < btns.length; j++) {
      btns[j].addEventListener('click', function (e) {
        activeGroup = e.currentTarget.getAttribute('data-group');
        showFavsOnly = activeGroup === 'Favoriler';
        renderGroups();
        renderChannels();
      });
    }
  }

  function renderChannels() {
    var list = visibleChannels();
    countEl.textContent = list.length + ' kanal';
    var html = '';
    for (var i = 0; i < list.length; i++) {
      var c = list[i];
      var active = c.url === activeUrl;
      var fav = isFav(c.url);
      var logo = c.logo ? '<img src="' + esc(c.logo) + '" onerror="this.style.display=\'none\'" />' : esc((c.name || 'K').charAt(0));
      html += '<div class="ch' + (active ? ' active' : '') + '" data-url="' + esc(c.url) + '" tabindex="0">' +
        '<div class="ch-logo">' + logo + '</div>' +
        '<div style="flex:1;min-width:0"><div class="ch-name">' + esc(c.name) + '</div><div class="ch-meta">' + esc(c.group || '') + '</div></div>' +
        '<button class="ch-fav' + (fav ? ' on' : '') + '" data-fav="' + esc(c.url) + '" title="Favori">' + (fav ? '★' : '☆') + '</button>' +
      '</div>';
    }
    channelsEl.innerHTML = html;
    var items = channelsEl.querySelectorAll('.ch');
    for (var k = 0; k < items.length; k++) {
      items[k].addEventListener('click', function (e) {
        if (e.target && e.target.getAttribute && e.target.getAttribute('data-fav')) return;
        playByUrl(e.currentTarget.getAttribute('data-url'));
      });
      items[k].addEventListener('keydown', function (e) {
        if (e.keyCode === 13 || e.keyCode === 32) { e.preventDefault(); playByUrl(e.currentTarget.getAttribute('data-url')); }
      });
    }
    var favBtns = channelsEl.querySelectorAll('.ch-fav');
    for (var f = 0; f < favBtns.length; f++) {
      favBtns[f].addEventListener('click', function (e) {
        e.stopPropagation();
        toggleFav(e.currentTarget.getAttribute('data-fav'));
        renderGroups();
        renderChannels();
      });
    }
  }

  function findChannel(url) {
    for (var i = 0; i < channels.length; i++) if (channels[i].url === url) return channels[i];
    return null;
  }

  function playByUrl(url) {
    var c = findChannel(url);
    if (!c) return;
    activeUrl = url;
    nowName.textContent = c.name;
    nowGroup.textContent = c.group || 'Genel';
    playerEmpty.className = 'player-empty hidden';
    renderChannels();
    playStream(url);
  }

  function playStream(url) {
    if (hls) { try { hls.destroy(); } catch (e) {} hls = null; }
    video.pause();
    video.removeAttribute('src');
    video.load();
    var isM3u8 = url.toLowerCase().indexOf('.m3u8') !== -1;
    if (isM3u8 && window.Hls && Hls.isSupported()) {
      hls = new Hls({ enableWorker: true, lowLatencyMode: true });
      hls.loadSource(url);
      hls.attachMedia(video);
      hls.on(Hls.Events.MANIFEST_PARSED, function () { video.play().catch(function(){}); });
      hls.on(Hls.Events.ERROR, function (event, data) {
        if (data && data.fatal) { msg('Oynatma hatası: ' + (data.type || 'bilinmiyor')); }
      });
    } else if (video.canPlayType('application/vnd.apple.mpegurl') || !isM3u8) {
      video.src = url;
      video.play().catch(function () {});
    } else {
      video.src = url;
      video.play().catch(function () {});
    }
  }

  function getParam(k) { try { return new URLSearchParams(window.location.search).get(k); } catch (e) { return null; } }

  function loadFromSource(force) {
    var paramUrl = getParam('source') || getParam('url');
    var paramName = getParam('name');
    if (paramUrl) {
      setStored(STORAGE_URL, paramUrl);
      if (paramName) setStored(STORAGE_NAME, paramName);
      upsertSource(paramName || 'Kaynak', paramUrl);
    }
    var url = getStored(STORAGE_URL);
    var name = getStored(STORAGE_NAME) || 'VineCast Ev Ağı';
    subtitle.textContent = name + ' • LG webOS / Tarayıcı uyumlu';
    urlInput.value = url || '';
    nameInput.value = name === 'VineCast Ev Ağı' ? '' : name;
    renderQr(url || '');
    renderSources();

    var cache = getStored(STORAGE_CACHE);
    if (!force && cache) {
      var parsed = parseM3U(cache);
      if (parsed.length > 0) { channels = parsed; afterLoad(); return; }
    }
    if (url) {
      msg('Liste yükleniyor...');
      fetch(url).then(function (r) {
        if (!r.ok) throw new Error('HTTP ' + r.status);
        return r.text();
      }).then(function (text) {
        var parsed = parseM3U(text);
        if (parsed.length === 0) throw new Error('Kanal bulunamadı');
        setStored(STORAGE_CACHE, text);
        channels = parsed;
        msg('Yüklendi: ' + parsed.length + ' kanal.');
        afterLoad();
      }).catch(function (e) {
        if (cache) {
          var p = parseM3U(cache);
          if (p.length > 0) { channels = p; afterLoad(); msg('Önbellekten yüklendi.'); return; }
        }
        channels = demo.slice();
        afterLoad();
        msg('URL yüklenemedi (' + (e && e.message ? e.message : e) + '). Demo liste gösteriliyor. Not: M3U sunucusu CORS izni vermiyorsa X96Q uygulamasını kullanın.');
      });
    } else {
      channels = demo.slice();
      afterLoad();
    }
  }

  function afterLoad() { renderGroups(); renderChannels(); if (!activeUrl && channels.length > 0) { nowName.textContent = channels[0].name; nowGroup.textContent = channels[0].group || 'Genel'; } }

  function renderSources() {
    var list = getSources();
    var current = getStored(STORAGE_URL) || '';
    if (!list.length) { sourcesListEl.innerHTML = '<div class="muted small">Henüz kayıtlı kaynak yok.</div>'; return; }
    var html = '';
    for (var i = 0; i < list.length; i++) {
      var s = list[i];
      var active = s.url === current;
      html += '<div class="src-row' + (active ? ' active' : '') + '">' +
        '<div class="src-main" data-use="' + esc(s.url) + '" data-name="' + esc(s.name) + '">' +
          '<div class="src-name">' + esc(s.name || 'Kaynak') + (active ? ' (aktif)' : '') + '</div>' +
          '<div class="src-url">' + esc(s.url) + '</div>' +
        '</div>' +
        '<button class="src-del" data-del="' + esc(s.url) + '">Sil</button>' +
      '</div>';
    }
    sourcesListEl.innerHTML = html;
    var mains = sourcesListEl.querySelectorAll('[data-use]');
    for (var m = 0; m < mains.length; m++) {
      mains[m].addEventListener('click', function (e) {
        var u = e.currentTarget.getAttribute('data-use');
        var n = e.currentTarget.getAttribute('data-name') || 'Kaynak';
        urlInput.value = u; nameInput.value = n; renderQr(u); msg('Kaynak seçildi. Yüklemek için "Kaydet ve Yükle"ye basın.');
      });
    }
    var dels = sourcesListEl.querySelectorAll('[data-del]');
    for (var d = 0; d < dels.length; d++) {
      dels[d].addEventListener('click', function (e) {
        removeSource(e.currentTarget.getAttribute('data-del')); renderSources();
      });
    }
  }

  function openModal() { modal.className = 'modal'; urlInput.focus(); renderQr(urlInput.value.trim()); renderSources(); }
  function closeModal() { modal.className = 'modal hidden'; msg(''); }
  function msg(t) { msgEl.textContent = t || ''; }

  function renderQr(text) {
    qrEl.innerHTML = '';
    if (!text) return;
    try { new QRCode(qrEl, { text: text, width: 140, height: 140, colorDark: '#111111', colorLight: '#ffffff', correctLevel: QRCode.CorrectLevel.M }); } catch (e) {}
  }

  function saveSource() {
    var url = urlInput.value.trim();
    var name = nameInput.value.trim() || 'Ev Listem';
    if (!url) { msg('URL boş olamaz.'); return; }
    if (url.indexOf('http://') !== 0 && url.indexOf('https://') !== 0) { msg('URL http:// veya https:// ile başlamalı.'); return; }
    setStored(STORAGE_URL, url);
    setStored(STORAGE_NAME, name);
    upsertSource(name, url);
    subtitle.textContent = name + ' • LG webOS / Tarayıcı uyumlu';
    renderQr(url);
    closeModal();
    loadFromSource(true);
  }

  $('btn-source').addEventListener('click', openModal);
  $('btn-close').addEventListener('click', closeModal);
  $('btn-save').addEventListener('click', saveSource);
  $('btn-refresh').addEventListener('click', function () { loadFromSource(true); });
  $('btn-fav-view').addEventListener('click', function () { activeGroup = 'Favoriler'; showFavsOnly = true; renderGroups(); renderChannels(); });
  urlInput.addEventListener('input', function () { renderQr(urlInput.value.trim()); });
  searchEl.addEventListener('input', function (e) { searchTerm = (e.target.value || '').trim().toLowerCase(); renderChannels(); });
  modal.addEventListener('click', function (e) { if (e.target === modal) closeModal(); });
  document.addEventListener('keydown', function (e) { if ((e.keyCode === 27 || e.keyCode === 461) && modal.className.indexOf('hidden') === -1) { closeModal(); } });

  loadFromSource(false);
})();
