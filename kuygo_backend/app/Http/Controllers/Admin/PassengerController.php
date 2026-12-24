<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Passenger;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PassengerController extends Controller
{
    public function index(Request $request): View
    {
        $query = Passenger::query()->withCount('orders')->latest();

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($sub) use ($q) {
                $sub->where('name', 'like', "%{$q}%")
                    ->orWhere('email', 'like', "%{$q}%")
                    ->orWhere('phone', 'like', "%{$q}%");
            });
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        $passengers = $query->paginate(15)->withQueryString();

        return view('admin.passengers.index', compact('passengers'));
    }

    public function updateStatus(Request $request, Passenger $passenger): RedirectResponse
    {
        $data = $request->validate([
            'status' => ['required', 'in:active,suspended'],
        ]);

        $passenger->update($data);

        return back()->with('success', "Status passenger {$passenger->name} diubah menjadi {$passenger->status}.");
    }

    public function destroy(Passenger $passenger): RedirectResponse
    {
        $name = $passenger->name;
        $passenger->delete();

        return back()->with('success', "Passenger {$name} dihapus.");
    }
}
