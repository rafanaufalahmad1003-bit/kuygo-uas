@extends('admin.layout')

@section('title', 'Dashboard')
@section('subtitle', 'Ringkasan data KuyGo dari database MySQL')

@section('content')
    <div class="cards">
        <div class="card">
            <div class="label">Pengguna</div>
            <div class="value">{{ $stats['passengers'] }}</div>
            <div class="hint">Total passenger terdaftar</div>
        </div>
        <div class="card">
            <div class="label">Driver</div>
            <div class="value">{{ $stats['drivers'] }}</div>
            <div class="hint">{{ $stats['drivers_online'] }} online · {{ $stats['drivers_pending'] }} menunggu verifikasi</div>
        </div>
        <div class="card">
            <div class="label">Pesanan</div>
            <div class="value">{{ $stats['orders'] }}</div>
            <div class="hint">{{ $stats['orders_in_progress'] }} berjalan · {{ $stats['orders_completed'] }} selesai · {{ $stats['orders_cancelled'] }} batal</div>
        </div>
        <div class="card">
            <div class="label">Pendapatan &amp; Midtrans</div>
            <div class="value" style="font-size:20px">Rp {{ number_format($stats['revenue'], 0, ',', '.') }}</div>
            <div class="hint">
                Midtrans: Rp {{ number_format($stats['midtrans_revenue'], 0, ',', '.') }} ·
                Tunai: Rp {{ number_format($stats['cash_revenue'], 0, ',', '.') }}
            </div>
        </div>
    </div>

    <div class="grid-2">
        <div class="panel">
            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:12px;">
                <h2 style="margin:0;">Perjalanan Penumpang &amp; Driver</h2>
                <a class="btn ghost small" href="{{ route('admin.trips.index') }}">Lihat Semua</a>
            </div>
            <table>
                <thead>
                <tr>
                    <th>Kode</th>
                    <th>Penumpang &amp; Driver</th>
                    <th>Rute</th>
                    <th>Tarif &amp; Bayar</th>
                    <th>Status</th>
                </tr>
                </thead>
                <tbody>
                @forelse ($recentOrders as $order)
                    <tr>
                        <td>
                            <strong>{{ $order->order_code }}</strong>
                            <br><small>{{ optional($order->ordered_at ?? $order->created_at)->format('d/m H:i') }}</small>
                        </td>
                        <td>
                            <strong>{{ $order->passenger->name ?? '-' }}</strong>
                            <br><small>Driver: {{ $order->driver->name ?? 'Belum ada' }}</small>
                        </td>
                        <td>{{ $order->pickup_address }} <small>→</small> {{ $order->destination_address }}</td>
                        <td>
                            Rp {{ number_format($order->fare, 0, ',', '.') }}
                            <br><small>{{ $order->payment_method ?: '-' }} · {{ $order->payment_status === 'paid' ? 'Lunas' : 'Belum Bayar' }}</small>
                        </td>
                        <td><span class="badge {{ $order->statusBadge() }}">{{ $order->statusLabel() }}</span></td>
                    </tr>
                @empty
                    <tr><td colspan="5" class="empty">Belum ada pesanan.</td></tr>
                @endforelse
                </tbody>
            </table>
        </div>

        <div class="panel">
            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:12px;">
                <h2 style="margin:0;">Status Perjalanan Driver</h2>
                <a class="btn ghost small" href="{{ route('admin.trips.index') }}">Monitor</a>
            </div>
            <table>
                <thead><tr><th>Tahap Perjalanan</th><th>Jumlah</th></tr></thead>
                <tbody>
                @foreach (\App\Models\Order::STATUS_META as $statusKey => $meta)
                    <tr>
                        <td>
                            <a href="{{ route('admin.trips.index', ['status' => $statusKey]) }}">
                                <span class="badge {{ $meta['badge'] }}">{{ $meta['label'] }}</span>
                            </a>
                        </td>
                        <td><strong>{{ $orderByStatus[$statusKey] ?? 0 }}</strong></td>
                    </tr>
                @endforeach
                </tbody>
            </table>
        </div>
    </div>

    <div class="grid-2">
        <div class="panel">
            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:12px;">
                <h2 style="margin:0;">Pembatalan Perjalanan ({{ $stats['orders_cancelled'] }})</h2>
                <a class="btn ghost small" href="{{ route('admin.trips.index', ['status' => 'cancelled']) }}">Semua Pembatalan</a>
            </div>
            <table>
                <thead>
                <tr>
                    <th>Kode</th>
                    <th>Penumpang / Driver</th>
                    <th>Rute</th>
                    <th>Tarif</th>
                </tr>
                </thead>
                <tbody>
                @forelse ($cancelledOrders as $cancel)
                    <tr>
                        <td>
                            <strong>{{ $cancel->order_code }}</strong>
                            <br><small>{{ optional($cancel->ordered_at ?? $cancel->created_at)->format('d/m H:i') }}</small>
                        </td>
                        <td>
                            {{ $cancel->passenger->name ?? '-' }}
                            <br><small>Driver: {{ $cancel->driver->name ?? '-' }}</small>
                        </td>
                        <td>{{ $cancel->pickup_address }} <small>→</small> {{ $cancel->destination_address }}</td>
                        <td>
                            <span class="badge red">Dibatalkan</span>
                            <br><small>Rp {{ number_format($cancel->fare, 0, ',', '.') }}</small>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="4" class="empty">Belum ada perjalanan yang dibatalkan.</td></tr>
                @endforelse
                </tbody>
            </table>
        </div>

        <div class="panel">
            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:12px; gap:8px; flex-wrap:wrap;">
                <div>
                    <h2 style="margin:0;">Integrasi Midtrans</h2>
                    <small style="color:var(--muted);">
                        @if ($midtransConfigured)
                            Terhubung (Mode {{ $midtransMode }}) · {{ $stats['payments_pending'] }} menunggu
                        @else
                            Server Key Midtrans belum diisi (mode simulasi)
                        @endif
                    </small>
                </div>
                <span class="badge {{ $midtransConfigured ? 'green' : 'amber' }}">
                    {{ $midtransConfigured ? 'Midtrans '.$midtransMode : 'Simulasi' }}
                </span>
            </div>
            <table>
                <thead>
                <tr>
                    <th>ID Midtrans</th>
                    <th>Metode / Tarif</th>
                    <th>Status</th>
                    <th>Aksi</th>
                </tr>
                </thead>
                <tbody>
                @forelse ($recentPayments as $payment)
                    <tr>
                        <td>
                            <strong>{{ $payment->order?->order_code ?? '-' }}-P{{ $payment->id }}</strong>
                            <br><small>{{ $payment->order?->passenger?->name ?? '-' }}</small>
                        </td>
                        <td>
                            {{ $payment->method }}
                            <br><small>Rp {{ number_format($payment->amount, 0, ',', '.') }}</small>
                        </td>
                        <td>
                            <span class="badge {{ $payment->status === 'paid' ? 'green' : ($payment->status === 'failed' ? 'red' : 'amber') }}">
                                {{ $payment->status === 'paid' ? 'Lunas' : ($payment->status === 'failed' ? 'Gagal' : 'Pending') }}
                            </span>
                        </td>
                        <td>
                            @if ($payment->status === 'pending' && $midtransConfigured && !in_array($payment->method, ['tunai', 'cash'], true))
                                <form method="POST" action="{{ route('admin.payments.sync', $payment) }}" class="inline">
                                    @csrf
                                    <button class="btn small primary" type="submit">Sync</button>
                                </form>
                            @else
                                <a class="btn small ghost" href="{{ route('admin.payments.index') }}">Detail</a>
                            @endif
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="4" class="empty">Belum ada transaksi.</td></tr>
                @endforelse
                </tbody>
            </table>
        </div>
    </div>
@endsection
