const { chromium } = require('playwright');

(async () => {
  console.log('🎬 Starting HONEST BBC iPlayer Diagnostic...');
  
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
  });
  
  const page = await context.newPage();

  try {
    console.log('🌐 Navigating to iPlayer...');
    await page.goto('https://www.bbc.co.uk/iplayer', { waitUntil: 'networkidle', timeout: 60000 });

    console.log('⏳ Waiting 15s for asynchronous geo-checks to complete...');
    await page.waitForTimeout(15000);

    const content = await page.content();
    
    // The specific error strings the user sees
    const blockPatterns = [
        "isn’t available in your region",
        "outside the UK",
        "available in the UK only",
        "location seems to be"
    ];

    const isBlocked = blockPatterns.some(pattern => content.includes(pattern));

    if (isBlocked) {
      console.log('❌ RESULT: Browser is GEO-BLOCKED.');
      // Find the specific element containing the error for the log
      const errorHandle = await page.locator('text=/available in your region|outside the UK/i').first();
      if (await errorHandle.isVisible()) {
          console.log(`📝 Detected Error: "${await errorHandle.innerText()}"`);
      }
    } else {
      console.log('✅ RESULT: Browser is UNBLOCKED!');
    }

    await page.screenshot({ path: 'iplayer-honest-check.png', fullPage: true });
    console.log(`📸 Screenshot saved to: iplayer-honest-check.png`);

  } catch (error) {
    console.error(`❌ ERROR: ${error.message}`);
  }

  await browser.close();
})();
