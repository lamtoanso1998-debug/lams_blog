import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { logger } from 'hono/logger';

const app = new Hono();

// --- MIDDLEWARE ---
// Ghi log các yêu cầu đến server để dễ theo dõi
app.use('*', logger());
// Cấu hình CORS để Frontend có thể gọi API mà không bị chặn
app.use('/api/*', cors({
  origin: '*', 
  allowMethods: ['POST', 'GET', 'OPTIONS'],
}));

// --- CONFIGURATION ---
const apiKey = ""; // Dán API Key Gemini của bạn vào đây
const modelName = "gemini-2.5-flash-preview-09-2025";
const apiUrl = `https://generativelanguage.googleapis.com/v1beta/models/${modelName}:generateContent?key=${apiKey}`;

// Chỉ dẫn hệ thống để AI biết cách cư xử
const systemPrompt = `Bạn là một chuyên gia về ngôn ngữ và giao tiếp văn minh. 
Nhiệm vụ của bạn là nhận các câu nói đầu vào (có thể chứa từ ngữ thô tục, chửi thề, nóng nảy bằng tiếng Việt) 
và chuyển đổi chúng thành một phiên bản lịch sự, văn minh, nhã nhặn nhưng vẫn giữ được nội dung cốt lõi.

Quy tắc:
1. Tuyệt đối không giữ lại từ chửi thề hoặc xúc phạm.
2. Nếu câu nói quá tiêu cực, hãy biến nó thành một lời góp ý chân thành.
3. Chỉ trả về kết quả là câu đã chỉnh sửa, không giải thích thêm.`;

/**
 * Hàm gọi API Gemini với cơ chế thử lại (Exponential Backoff)
 */
async function callGeminiAI(text, retries = 5, delay = 1000) {
  const payload = {
    contents: [{ parts: [{ text: text }] }],
    systemInstruction: { parts: [{ text: systemPrompt }] }
  };

  for (let i = 0; i < retries; i++) {
    try {
      const response = await fetch(apiUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
      });

      if (!response.ok) {
        throw new Error(`Gemini API error: ${response.status}`);
      }

      const data = await response.json();
      const resultText = data.candidates?.[0]?.content?.parts?.[0]?.text;
      return resultText ? resultText.trim() : "Không thể xử lý nội dung này.";
    } catch (error) {
      if (i === retries - 1) throw error;
      // Đợi một khoảng thời gian tăng dần trước khi thử lại
      await new Promise(res => setTimeout(res, delay));
      delay *= 2;
    }
  }
}

/**
 * API Endpoint để xử lý văn bản
 */
app.post('/api/clean-text', async (c) => {
  try {
    const body = await c.req.json();
    const { message } = body;

    if (!message) {
      return c.json({ error: "Vui lòng nhập nội dung" }, 400);
    }

    const politeResult = await callGeminiAI(message);
    
    return c.json({
      success: true,
      original: message,
      polite: politeResult
    });

  } catch (error) {
    console.error("AI Error:", error.message);
    return c.json({ error: "Đã xảy ra lỗi khi xử lý ngôn ngữ." }, 500);
  }
});

app.get('/', (c) => c.text('AI Polite API (Hono) đang hoạt động!'));

export default app;
