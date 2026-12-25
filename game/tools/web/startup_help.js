	function displayFailureNotice(err) {
		console.error(err);
		const noGL = missing.some(item => item.includes('WebGL2'));
		const gzipAvailable = typeof DecompressionStream === 'function';
		const reason = noGL ? 'Trình duyệt không cung cấp WebGL 2 cho trang này.'
			: !gzipAvailable ? 'Trình duyệt chưa hỗ trợ giải nén trò chơi.'
			: missing.length ? 'Trình duyệt chưa hỗ trợ đủ tính năng để chạy game.'
			: 'Không tải hoặc khởi động được trò chơi. Hãy kiểm tra kết nối rồi thử lại.';
		document.getElementById('od-fail-reason').textContent = reason;
		// Fixed vocabulary only: no URL, user agent, error text, save data or identifiers.
		const diag = 'OverDogs Web | phase=' + (missing.length ? 'features' : 'start')
			+ ' | WebGL2=' + (noGL ? 'unavailable' : 'not-reported-missing')
			+ ' | WebAssembly=' + (typeof WebAssembly === 'object' ? 'present' : 'absent')
			+ ' | gzip-stream=' + (gzipAvailable ? 'present' : 'absent');
		document.getElementById('od-retry').onclick = () => window.location.reload();
		document.getElementById('od-copy').onclick = async () => {
			const result = document.getElementById('od-copy-status');
			try {
				await navigator.clipboard.writeText(diag);
				result.textContent = 'Đã sao chép chẩn đoán.';
			} catch (_) {
				const field = document.getElementById('od-diagnostics');
				field.value = diag;
				field.hidden = false;
				field.focus();
				field.select();
				result.textContent = 'Chọn Sao chép để lấy nội dung bên dưới.';
			}
		};
		statusOverlay.classList.add('od-failed');
		setStatusMode('notice');
		initializing = false;
		document.getElementById('od-fail-title').focus();
	}
