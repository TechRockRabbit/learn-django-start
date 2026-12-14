from django.shortcuts import render
from django.shortcuts import HttpResponse


def pg_inicial(request):
    return HttpResponse("Bem-vindo à página inicial do Invistame!")

def contato(request):
    return HttpResponse("CONTAtoooo! tudo carai")

def minha_historia(request):
    pessoa = {'nome': 'João', 'idade': 40}
    return render(request, 'investimentos/minha_historia.html', {'pessoa': pessoa})