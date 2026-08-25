const productsBody = document.querySelector('#products');
const productCount = document.querySelector('#product-count');
const form = document.querySelector('#product-form');
const submitButton = document.querySelector('#submit-button');
const errorMessage = document.querySelector('#error-message');
const successMessage = document.querySelector('#success-message');
// Nginx proxies /api in deployment. A static local development server uses Spring Boot directly.
const apiBase = window.location.port && window.location.port !== '80' && window.location.port !== '443'
  ? 'http://localhost:8080'
  : '/api';

function showNotice(element, message) {
  errorMessage.hidden = true;
  successMessage.hidden = true;
  if (message) {
    element.textContent = message;
    element.hidden = false;
  }
}

function formatPrice(value) {
  return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' }).format(value);
}

function renderProducts(items) {
  productCount.textContent = `${items.length} ${items.length === 1 ? 'product' : 'products'} available`;
  if (!items.length) {
    productsBody.innerHTML = '<tr><td colspan="3" class="empty">Your catalog is ready for its first product.</td></tr>';
    return;
  }
  productsBody.replaceChildren(...items.map((item) => {
    const row = document.createElement('tr');
    [item.name, formatPrice(item.price), `${item.stock} units`].forEach((value) => {
      const cell = document.createElement('td');
      cell.textContent = value;
      row.append(cell);
    });
    return row;
  }));
}

async function loadProducts() {
  try {
    const response = await fetch(`${apiBase}/items`);
    if (!response.ok) throw new Error('We could not load the catalog. Please refresh and try again.');
    renderProducts(await response.json());
  } catch (error) {
    productCount.textContent = 'Catalog unavailable';
    productsBody.innerHTML = '<tr><td colspan="3" class="empty">Products are temporarily unavailable.</td></tr>';
    showNotice(errorMessage, error.message);
  }
}

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  showNotice(successMessage, '');
  const data = Object.fromEntries(new FormData(form));
  const payload = { name: data.name, price: Number(data.price), stock: Number(data.stock) };
  submitButton.disabled = true;
  submitButton.textContent = 'Adding...';
  try {
    const response = await fetch(`${apiBase}/items`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error || 'We could not add that product.');
    form.reset();
    showNotice(successMessage, `${result.name} was added to your catalog.`);
    await loadProducts();
  } catch (error) {
    showNotice(errorMessage, error.message);
  } finally {
    submitButton.disabled = false;
    submitButton.innerHTML = 'Add to catalog <span aria-hidden="true">→</span>';
  }
});

loadProducts();
