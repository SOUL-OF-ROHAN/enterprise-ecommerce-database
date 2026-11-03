import express, { Request, Response } from 'express';
import dotenv from 'dotenv';
import { dbPool, prisma } from './config/database';
import { OrderController } from './controllers/orderController';
import { InventoryService } from './services/inventoryService';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());

// Health & Database Connectivity Check
app.get('/health', async (_req: Request, res: Response) => {
  try {
    const dbRes = await dbPool.query('SELECT NOW() as current_time, version() as version;');
    res.status(200).json({
      status: 'UP',
      rdbms: 'PostgreSQL',
      version: dbRes.rows[0].version,
      serverTime: dbRes.rows[0].current_time,
    });
  } catch (error: any) {
    res.status(500).json({
      status: 'DOWN',
      error: error.message,
    });
  }
});

// Catalog & Product Endpoints
app.get('/api/catalog', async (_req: Request, res: Response) => {
  try {
    const catalog = await dbPool.query('SELECT * FROM v_product_catalog WHERE product_status = \'PUBLISHED\';');
    res.status(200).json({ success: true, count: catalog.rowCount, data: catalog.rows });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Inventory & Low-Stock Alerts
app.get('/api/inventory/low-stock', async (_req: Request, res: Response) => {
  try {
    const alerts = await InventoryService.getLowStockAlerts();
    res.status(200).json({ success: true, count: alerts.length, data: alerts });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

app.get('/api/inventory/:variantId/stock', async (req: Request, res: Response) => {
  try {
    const { variantId } = req.params;
    const warehouseId = req.query.warehouseId as string | undefined;
    const stock = await InventoryService.getAvailableStock(variantId, warehouseId);
    res.status(200).json({ success: true, variantId, availableStock: stock });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Order Lifecycle Endpoints
app.post('/api/orders/checkout', OrderController.placeOrder);
app.post('/api/orders/:orderId/pay', OrderController.processPayment);
app.post('/api/orders/:orderId/cancel', OrderController.cancelOrder);
app.get('/api/customers/:customerId/orders', OrderController.getCustomerOrders);

// Executive Analytics & Materialized Reports
app.get('/api/reports/monthly-sales', OrderController.getMonthlyReports);

// Customer Lifetime Metrics
app.get('/api/customers/:customerId/metrics', async (req: Request, res: Response) => {
  try {
    const { customerId } = req.params;
    const result = await dbPool.query(`SELECT fn_get_customer_lifetime_metrics($1) AS metrics;`, [customerId]);
    res.status(200).json({ success: true, data: result.rows[0].metrics });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

if (process.env.NODE_ENV !== 'test') {
  app.listen(PORT, () => {
    console.log(`Enterprise E-Commerce Backend Service running at http://localhost:${PORT}`);
  });
}

export default app;
