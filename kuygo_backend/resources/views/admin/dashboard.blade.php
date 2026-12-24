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
            <div class="hint">{{ $stats['orders_completed'] }} selesai</div>
        </div>
        <div class="card">
            <div class="label">Pendapatan</div>
            <div class="value" style="font-size:20px">Rp {{ number_format($stats['revenue'], 0, ',', '.') }}</div>
            <div class="hint">Total pembayaran lunas</div>
        </div>
    </div>

    <div class="grid-2">
        <div class="panel">
            <h2>Pesanan Terbaru</h2>
            <table>
                <thead>
                <tr>
                    <th>Kode</th>
                    <th>Penumpang</th>
                    <th>Rute</th>
                    <th>Tarif</th>
                    <th>Status</th>
                </tr>
                </thead>
                <tbody>
                @forelse ($recentOrders as $order)
                    <tr>
                        <td><strong>{{ $order->order_code }}</strong></td>
                        <td>{{ $order->passenger->name ?? '-' }}</td>
                        <td>{{ $order->pickup_address }} <small>→</small> {{ $order->destination_address }}</td>
                        <td>Rp {{ number_format($order->fare, 0, ',', '.') }}</td>
                        <td><span class="badge {{ in_array($order->status, ['completed']) ? 'green' : ($order->status === 'cancelled' ? 'red' : 'blue') }}">{{ $order->status }}</span></td>
                    </tr>
                @empty
                    <tr><td colspan="5" class="empty">Belum ada pesanan.</td></tr>
                @endforelse
                </tbody>
            </table>
        </div>

        <div class="panel">
            <h2>Status Pesanan</h2>
            <table>
                <thead><tr><th>Status</th><th>Jumlah</th></tr></thead>
                <tbody>
                @forelse ($orderByStatus as $status => $total)
                    <tr>
                        <td><span class="badge {{ $status === 'completed' ? 'green' : ($status === 'cancelled' ? 'red' : 'blue') }}">{{ $status }}</span></td>
                        <td><strong>{{ $total }}</strong></td>
                    </tr>
                @empty
                    <tr><td colspan="2" class="empty">Belum ada data.</td></tr>
                @endforelse
                </tbody>
            </table>
        </div>
    </div>
@endsection
