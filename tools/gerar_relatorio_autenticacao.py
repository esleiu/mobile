from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
)


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / 'output' / 'pdf' / 'relatorio_autenticacao_segura.pdf'


def footer(canvas, document):
    canvas.saveState()
    width, _ = A4
    canvas.setStrokeColor(colors.HexColor('#B8C0CC'))
    canvas.line(18 * mm, 13 * mm, width - 18 * mm, 13 * mm)
    canvas.setFont('Helvetica', 8)
    canvas.setFillColor(colors.HexColor('#4B5563'))
    canvas.drawString(18 * mm, 8.5 * mm, 'Quem é o Impostor - Autenticação JWT')
    canvas.drawRightString(
        width - 18 * mm,
        8.5 * mm,
        f'Página {document.page}',
    )
    canvas.restoreState()


def build_pdf():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    styles = getSampleStyleSheet()
    title = ParagraphStyle(
        'TitleCustom',
        parent=styles['Title'],
        fontName='Helvetica-Bold',
        fontSize=18,
        leading=22,
        textColor=colors.HexColor('#0B2A55'),
        alignment=TA_CENTER,
        spaceAfter=4 * mm,
    )
    subtitle = ParagraphStyle(
        'Subtitle',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=12,
        textColor=colors.HexColor('#4B5563'),
        alignment=TA_CENTER,
        spaceAfter=5 * mm,
    )
    heading = ParagraphStyle(
        'HeadingCustom',
        parent=styles['Heading2'],
        fontName='Helvetica-Bold',
        fontSize=11.5,
        leading=14,
        textColor=colors.HexColor('#0B2A55'),
        spaceBefore=2.7 * mm,
        spaceAfter=1.3 * mm,
        keepWithNext=True,
    )
    body = ParagraphStyle(
        'BodyCustom',
        parent=styles['BodyText'],
        fontName='Helvetica',
        fontSize=9.2,
        leading=12.2,
        alignment=TA_JUSTIFY,
        textColor=colors.HexColor('#1F2937'),
        spaceAfter=1.8 * mm,
    )
    bullet = ParagraphStyle(
        'BulletCustom',
        parent=body,
        leftIndent=5 * mm,
        firstLineIndent=-3.2 * mm,
        spaceAfter=1 * mm,
    )

    document = SimpleDocTemplate(
        str(OUTPUT),
        pagesize=A4,
        rightMargin=18 * mm,
        leftMargin=18 * mm,
        topMargin=16 * mm,
        bottomMargin=18 * mm,
        title='Relatório - Comunicação segura com API REST e JWT',
        author='Projeto Quem e o Impostor',
    )

    story = [
        Paragraph('Comunicação segura com API REST e JWT', title),
        Paragraph(
            'Relatório técnico - Projeto Quem é o Impostor - Flutter + Django REST Framework',
            subtitle,
        ),
        Paragraph('Contexto e implementação', heading),
        Paragraph(
            'O projeto foi ampliado com uma API em Django REST Framework e '
            'SimpleJWT, seguindo o contrato apresentado nos exemplos do '
            'professor. O login usa <b>POST /api/token/</b> com '
            '<b>username</b> e <b>password</b>. A resposta JSON fornece '
            '<b>access</b> e <b>refresh</b>. O aplicativo armazena somente o '
            'access token e o recupera para consultar '
            '<b>GET /api/categorias/</b> com '
            '<b>Authorization: Bearer &lt;token&gt;</b>. A lista apresenta id, '
            'nome e palavras de cada categoria.',
            body,
        ),
        Paragraph(
            'O cliente diferencia servidor indisponível, timeout, credenciais '
            'inválidas, token expirado, JSON inválido e falhas de leitura ou '
            'gravação segura. Uma resposta 401 remove o token e devolve o '
            'usuário automaticamente ao login.',
            body,
        ),
        Paragraph('Por que utilizar flutter_secure_storage', heading),
        Paragraph(
            'O JWT representa uma credencial temporária e permite acessar '
            'recursos em nome do usuário. Por isso ele é salvo com '
            '<b>flutter_secure_storage</b>, que utiliza os mecanismos '
            'protegidos do sistema operacional, como Keychain no iOS e '
            'Keystore/armazenamento cifrado no Android. O token não aparece na '
            'interface nem é enviado a logs. No logout ou em uma resposta 401, '
            'ele é removido.',
            body,
        ),
        Paragraph('Quando utilizar SharedPreferences', heading),
        Paragraph(
            'SharedPreferences é adequado para valores simples e não '
            'sensíveis, como tema, opções de interface, últimos jogadores, '
            'histórico da partida ou última busca. Esses dados podem ficar '
            'acessíveis em arquivos de preferências e não devem ser tratados '
            'como um cofre de credenciais. O projeto mantém preferências e '
            'dados do jogo nesse mecanismo, mas nunca armazena nele o JWT ou a '
            'senha.',
            body,
        ),
        Paragraph('HTTPS e proteção dos dados em trânsito', heading),
        Paragraph(
            'HTTPS usa TLS para oferecer confidencialidade, integridade e '
            'autenticação do servidor durante o transporte. Isso reduz o risco '
            'de leitura e alteração das credenciais e do token por terceiros '
            'na rede. O HTTP atual é permitido apenas no debug local. A '
            'variante Android release bloqueia tráfego sem criptografia e a '
            'configuração de produção exige URL HTTPS, proxy TLS confiável, '
            'segredo Django forte e redirecionamento para HTTPS.',
            body,
        ),
        PageBreak(),
        Paragraph('Análise sobre o pacote Encrypt', heading),
        Paragraph(
            '<b>Decisão: não adicionar Encrypt neste projeto.</b> HTTPS já '
            'protege os dados em transito e flutter_secure_storage protege o '
            'token em repouso. Uma camada no nível da aplicação seria '
            'justificável para sigilo ponta a ponta, campos que precisem '
            'continuar cifrados no próprio servidor ou arquivos que saiam do '
            'armazenamento seguro.',
            body,
        ),
        Paragraph(
            '<b>Vantagens:</b> defesa adicional em cenários específicos e '
            'menor exposição do conteúdo a intermediários autorizados.',
            body,
        ),
        Paragraph(
            '<b>Desvantagens:</b> gerenciamento e rotação de chaves, risco de '
            'chave embutida no aplicativo, maior complexidade, impacto em '
            'desempenho e dificuldade de busca e depuração. Sem um requisito '
            'ponta a ponta, Encrypt duplicaria proteções existentes e poderia '
            'criar uma falsa sensação de segurança.',
            body,
        ),
        Paragraph('Principais dificuldades encontradas', heading),
        Paragraph(
            '- Compatibilizar o contrato SimpleJWT do professor com o modelo '
            'de categorias do jogo.',
            bullet,
        ),
        Paragraph(
            '- Distinguir erros de rede, timeout, autenticação, JSON e '
            'armazenamento seguro sem mostrar dados sensíveis.',
            bullet,
        ),
        Paragraph(
            '- Garantir que qualquer 401 limpe a sessão antes do '
            'redirecionamento.',
            bullet,
        ),
        Paragraph(
            '- Permitir HTTP somente no desenvolvimento sem enfraquecer a '
            'compilação release.',
            bullet,
        ),
        Paragraph(
            '- Preservar SharedPreferences para preferências enquanto o JWT '
            'usa outro mecanismo.',
            bullet,
        ),
        Paragraph('Validação realizada', heading),
        Paragraph(
            'Foram criados testes Django para credenciais inválidas, emissão '
            'do par JWT, consulta protegida e token inválido. No Flutter, os '
            'testes comprovam a leitura da resposta SimpleJWT, o envio do '
            'Bearer token, a desserialização dos três atributos, o tratamento '
            'de JSON inválido e a remoção da sessão em 401. A análise estática '
            'do Flutter e os testes dos dois projetos foram executados sem '
            'erros.',
            body,
        ),
        Paragraph('Conclusão', heading),
        Paragraph(
            'A implementação cobre o ciclo solicitado: autenticação, leitura '
            'de JSON, armazenamento seguro, consulta autorizada, expiração da '
            'sessão e comunicação protegida em produção. A separação entre '
            'flutter_secure_storage e SharedPreferences reduz a exposicao de '
            'credenciais e deixa claro o papel de cada tecnologia.',
            body,
        ),
        Spacer(1, 4 * mm),
        Paragraph(
            '<b>Referência didática:</b> graconlima/DDM-HIBRIDO-2026.1 e '
            'graconlima/biblioteca, branch aut_jwt.',
            ParagraphStyle(
                'Reference',
                parent=body,
                fontSize=8.4,
                textColor=colors.HexColor('#4B5563'),
            ),
        ),
    ]

    document.build(story, onFirstPage=footer, onLaterPages=footer)
    print(OUTPUT)


if __name__ == '__main__':
    build_pdf()
