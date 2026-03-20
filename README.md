<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>AI Lọc Ngôn Ngữ Văn Minh</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css" rel="stylesheet">
    <style>
        @import url('https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap');
        body { font-family: 'Inter', sans-serif; }
        .glass-morphism {
            background: rgba(255, 255, 255, 0.95);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(255, 255, 255, 0.2);
        }
        .loader {
            border: 3px solid #f3f3f3;
            border-top: 3px solid #3b82f6;
            border-radius: 50%;
            width: 20px;
            height: 20px;
            animation: spin 1s linear infinite;
        }
        @keyframes spin { 0% { transform: rotate(0deg); } 100% { transform: rotate(360deg); } }
    </style>
</head>
<body class="bg-slate-50 min-h-screen flex items-center justify-center p-4">

    <div class="max-w-2xl w-full space-y-6">
        <!-- Header -->
        <div class="text-center space-y-2">
            <h1 class="text-3xl font-extrabold text-slate-900 tracking-tight">AI Ngôn Ngữ Văn Minh</h1>
            <p class="text-slate-500">Chuyển đổi những câu nói thô tục, nóng nảy thành lời nói lịch sự và tích cực.</p>
        </div>

        <!-- Main Card -->
        <div class="glass-morphism rounded-2xl shadow-xl overflow-hidden p-6 md:p-8 space-y-6">
            
            <!-- Input Section -->
            <div class="space-y-2">
                <label class="block text-sm font-semibold text-slate-700">Câu nói ban đầu:</label>
                <textarea id="userInput" 
                    placeholder="Nhập câu nói cần chỉnh sửa ở đây..." 
                    class="w-full h-32 p-4 rounded-xl border border-slate-200 focus:ring-2 focus:ring-blue-500 focus:border-transparent transition-all outline-none resize-none text-slate-700"
                ></textarea>
            </div>

            <!-- Action Button -->
            <button id="transformBtn" 
                class="w-full bg-blue-600 hover:bg-blue-700 text-white font-bold py-4 rounded-xl shadow-lg shadow-blue-200 transition-all flex items-center justify-center space-x-2 active:scale-[0.98]">
                <span id="btnText">Chỉnh sửa văn minh ngay</span>
                <div id="btnLoader" class="loader hidden"></div>
            </button>

            <!-- Result Section -->
            <div id="resultContainer" class="hidden space-y-2 animate-in fade-in slide-in-from-bottom-4 duration-500">
                <label class="block text-sm font-semibold text-slate-700">Kết quả văn minh:</label>
                <div class="relative group">
                    <div id="resultText" class="w-full min-h-[100px] p-4 rounded-xl bg-green-50 border border-green-200 text-green-800 leading-relaxed italic">
                        <!-- AI Response goes here -->
                    </div>
                    <button onclick="copyResult()" class="absolute top-2 right-2 p-2 text-green-600 hover:bg-green-100 rounded-lg transition-colors" title="Sao chép">
                        <i class="fa-regular fa-copy"></i>
                    </button>
                </div>
            </div>

            <!-- Error Box -->
            <div id="errorBox" class="hidden p-4 rounded-xl bg-red-50 border border-red-200 text-red-600 text-sm">
                <i class="fa-solid fa-circle-exclamation mr-2"></i>
                <span id="errorMessage">Đã có lỗi xảy ra. Vui lòng thử lại.</span>
            </div>
        </div>

        <p class="text-center text-xs text-slate-400">Powered by Gemini AI • Luôn tôn trọng người đối diện</p>
    </div>

    <script>
        const apiKey = ""; // API key will be injected at runtime
        const userInput = document.getElementById('userInput');
        const transformBtn = document.getElementById('transformBtn');
        const btnText = document.getElementById('btnText');
        const btnLoader = document.getElementById('btnLoader');
        const resultContainer = document.getElementById('resultContainer');
        const resultText = document.getElementById('resultText');
        const errorBox = document.getElementById('errorBox');
        const errorMessage = document.getElementById('errorMessage');

        const systemPrompt = `Bạn là một chuyên gia về ngôn ngữ và giao tiếp văn minh. 
        Nhiệm vụ của bạn là nhận các câu nói đầu vào (có thể chứa từ ngữ thô tục, chửi thề, nóng nảy, hoặc thiếu lịch sự bằng tiếng Việt) 
        và chuyển đổi chúng thành một phiên bản lịch sự, văn minh, nhã nhặn nhưng vẫn giữ được nội dung cốt lõi và ý định của người nói.
        
        Quy tắc:
        1. Tuyệt đối không giữ lại từ chửi thề hoặc xúc phạm.
        2. Nếu câu nói quá tiêu cực, hãy biến nó thành một lời góp ý chân thành hoặc một cách diễn đạt cảm xúc tích cực hơn.
        3. Chỉ trả về kết quả là câu đã chỉnh sửa, không giải thích thêm.
        4. Nếu câu nói đã văn minh sẵn, hãy tinh chỉnh cho nó hay hơn hoặc giữ nguyên.`;

        async function transformText(text, retries = 5, delay = 1000) {
            const url = `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-09-2025:generateContent?key=${apiKey}`;
            
            const payload = {
                contents: [{ parts: [{ text: text }] }],
                systemInstruction: { parts: [{ text: systemPrompt }] }
            };

            for (let i = 0; i < retries; i++) {
                try {
                    const response = await fetch(url, {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify(payload)
                    });

                    if (!response.ok) throw new Error('Network response was not ok');

                    const data = await response.json();
                    return data.candidates?.[0]?.content?.parts?.[0]?.text;
                } catch (err) {
                    if (i === retries - 1) throw err;
                    await new Promise(res => setTimeout(res, delay));
                    delay *= 2; // Exponential backoff
                }
            }
        }

        transformBtn.addEventListener('click', async () => {
            const text = userInput.value.trim();
            if (!text) return;

            // Reset UI
            errorBox.classList.add('hidden');
            resultContainer.classList.add('hidden');
            btnText.textContent = "Đang xử lý...";
            btnLoader.classList.remove('hidden');
            transformBtn.disabled = true;

            try {
                const politeText = await transformText(text);
                if (politeText) {
                    resultText.textContent = politeText;
                    resultContainer.classList.remove('hidden');
                }
            } catch (err) {
                errorMessage.textContent = "Không thể kết nối với AI. Vui lòng kiểm tra lại kết nối mạng hoặc thử lại sau.";
                errorBox.classList.remove('hidden');
            } finally {
                btnText.textContent = "Chỉnh sửa văn minh ngay";
                btnLoader.classList.add('hidden');
                transformBtn.disabled = false;
            }
        });

        function copyResult() {
            const text = resultText.textContent;
            const textArea = document.createElement("textarea");
            textArea.value = text;
            document.body.appendChild(textArea);
            textArea.select();
            try {
                document.execCommand('copy');
                const copyBtn = document.querySelector('.group button');
                copyBtn.innerHTML = '<i class="fa-solid fa-check"></i>';
                setTimeout(() => {
                    copyBtn.innerHTML = '<i class="fa-regular fa-copy"></i>';
                }, 2000);
            } catch (err) {
                console.error('Không thể sao chép', err);
            }
            document.body.removeChild(textArea);
        }
    </script>
</body>
</html>
