@extends('admin.layout')

@section('title', 'Pembayaran & Midtrans')
@section('subtitle', 'Riwayat transaksi Midtrans & tunai perjalanan KuyGo')

@section('content')
    <div class="cards">
        <div class="card">
            <div class="label">Status Midtrans</div>
            <div class="value" style="font-size:18px;">
                <span class="badge {{ $midtransConfigured ? 'green' : 'amber' }}">
                    {{ $midtransConfigured ? 'Terhubung ('.$midtransMode.')' : 'Mode Simulasi' }}
                </span>
            </div>
            <div class="hint">{{ $pendingCount }} transaksi menunggu konfirmasi</div>
        </div>
        <div class="card">
            <div class="label">Total Pembayaran Lunas</div>
            <div class="value" style="font-size:20px;">Rp {{ number_format($totalPaid, 0, ',', '.') }}</div>
            <div class="hint">Gabungan Midtrans &amp; Tunai</div>
        </div>
        <div class="card">
            <div class="label">Via Midtrans Online</div>
            <div class="value" style="font-size:20px; color:var(--accent);">Rp {{ number_format($totalMidtransPaid, 0, ',', '.') }}</div>
            <div class="hint">QRIS, GoPay, DANA, Transfer VA</div>
        </div>
        <div class="card">
            <div class="label">Via Tunai / Cash</div>
            <div class="value" style="font-size:20px; color:var(--green);">Rp {{ number_format($totalCashPaid, 0, ',', '.') }}</div>
            <div class="hint">Pembayaran langsung ke driver</div>
        </div>
    </div>

    <div class="panel">
        <form method="GET" class="filters">
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari kode order atau metode">
            <select name="status">
                <option value="">Semua status</option>
                @foreach (['pending', 'paid', 'failed'] as $status)
                    <option value="{{ $status }}" @selected(request('status') === $status)>{{ $status }}</option>
                @endforeach
            </select>
            <button class="btn primary" type="submit">Cari</button>
            <a class="btn ghost" href="{{ route('admin.payments.index') }}">Reset</a>
        </form>

        <table>
            <thead>
            <tr>
                <th>ID &amp; Ref Midtrans</th>
                <th>Order</th>
                <th>Penumpang</th>
                <th>Driver</th>
                <th>Metode</th>
                <th>Jumlah</th>
                <th>Status</th>
                <th>Waktu</th>
                <th>Midtrans Sync</th>
            </tr>
            </thead>
            <tbody>
            @forelse ($payments as $payment)
                <tr>
                    <td>
                        <strong>#{{ $payment->id }}</strong>
                        <br><small>{{ $payment->order?->order_code ?? '-' }}-P{{ $payment->id }}</small>
                    </td>
                    <td>
                        <strong>{{ $payment->order->order_code ?? '-' }}</strong>
                        <br><small>{{ $payment->order->pickup_address ?? '' }} → {{ $payment->order->destination_address ?? '' }}</small>
                    </td>
                    <td>{{ $payment->order->passenger->name ?? '-' }}</td>
                    <td>{{ $payment->order->driver->name ?? '-' }}</td>
                    <td>{{ $payment->method }}</td>
                    <td>Rp {{ number_format($payment->amount, 0, ',', '.') }}</td>
                    <td>
                        <span class="badge {{ $payment->status === 'paid' ? 'green' : ($payment->status === 'failed' ? 'red' : 'amber') }}">{{ $payment->status }}</span>
                    </td>
                    <td>
                        {{ $payment->paid_at ? $payment->paid_at->format('d/m/Y H:i') : '-' }}
                        <br><small>Dibuat {{ $payment->created_at?->format('d/m/Y H:i') }}</small>
                    </td>
                    <td>
                        @if ($payment->status === 'pending' && $midtransConfigured && !in_array($payment->method, ['tunai', 'cash'], true))
                            <form method="POST" action="{{ route('admin.payments.sync', $payment) }}" class="inline">
                                @csrf
                                <button class="btn small primary" type="submit">Sync Midtrans</button>
                            </form>
                        @elseif ($payment->status === 'paid')
                            <small style="color:var(--green); font-weight:700;">Terkonfirmasi</small>
                        @else
                            <small>-</small>
                        @endif
                    </td>
                </tr>
            @empty
                <tr><td colspan="9" class="empty">Tidak ada pembayaran.</td></tr>
            @endforelse
            </tbody>
        </table>

        {{ $payments->links('admin.pagination') }}
    </div>
@endsection
