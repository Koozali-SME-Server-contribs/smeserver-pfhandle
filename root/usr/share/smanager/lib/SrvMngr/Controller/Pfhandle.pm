package SrvMngr::Controller::Pfhandle;

#----------------------------------------------------------------------
# heading     : System
# description : E-Mail queue management
# navigation  : 4000 550
# menu  : A
#
# name : pfhandle,    method : get,  url : /pfhandle,  ctlact : Pfhandle#main
# name : pfhandle2,   method : post, url : /pfhandle,  ctlact : Pfhandle#do_update
# name : pfhandled,   method : get,  url : /pfhandle2,  ctlact : Pfhandle#do_update

# routes : end
# Copyright (C) 2005/2008 Peter Schubert, SACO Software and Consulting GmbH
#----------------------------------------------------------------------
use strict;
use warnings;
use Mojo::Base 'Mojolicious::Controller';

use esmith::FormMagick qw(gen_locale_date_string);
use esmith::ConfigDB::UTF8;

use Locale::gettext;
use SrvMngr::I18N;

use SrvMngr qw(theme_list init_session);

my $cdb;

sub main {

    my $c = shift;
    $c->app->log->info($c->log_req);
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    my %pfh_data = ();
    my $title = $c->l('pfh_TITLE');

    $pfh_data{'trt'} = 'LST';
    $pfh_data{'altq'} = 0;

    $c->stash( title => $title, pfh_data => \%pfh_data );
    $c->render('pfhandle');
};


sub do_update {

    my $c = shift;
    $c->app->log->info($c->log_req);
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    my %pfh_data = ();
    my $result = "";

    my $report_type = $c->param('Report_type');

    my $trt = $c->param('trt');
    $pfh_data{'trt'} = $trt;

    my $altq = $c->param('altq');
    $pfh_data{'altq'} = $altq;

    if ($trt eq 'LST') {
        if ($report_type =~ /^(\S+)$/) {
		$report_type = $1;
	} else {
	    $result = $c->l('INVALID_REPORT_TYPE') . " : $report_type";
	    $report_type = undef;
	}

	$altq = 0;
	my $function = $report_type || '';
	if ($function =~ s/^alt-//) {
	    $altq = 1;
	}
	$pfh_data{'altq'} = $altq;

	if ($function eq 'list-queues') {
	    $result = showListQueues ($c, $altq);
	} elsif ($function eq 'list-local-queue') {
	    $result = showListLocalQueue ($c, $altq);
	} elsif ($function eq 'list-remote-queue') {
	    $result = showListRemoteQueue ($c, $altq);
	} elsif ($function eq 'resend') {
	    $result = resend($c, $altq);
	}
	
	$pfh_data{'trt'} = 'REP';
    }


    if ($trt eq 'REP') {
	$c->redirect_to('/pfhandle');
    }


    if ($trt eq 'MSG') {
	my $msgid = $c->param('msgid');
	$result = $c->render_to_string(inline => showDeleteMessageNumber($c, $msgid, $altq, $report_type)) if $msgid;
	$pfh_data{'msgid'} = $msgid;
    }


    if ($trt eq 'DEL') {
	my $msgid = $c->param('msgid');
	$result = $c->render_to_string(inline => deleteMessageNumber($c, $msgid, $altq, $report_type)) if $msgid;
	my $message = $c->l('pfh_DELETE') . ' <br> ' . $msgid;
	#$c->app->log->info($message.' '.$result); 
    }


    my $title = $c->l('pfh_TITLE');
    $c->stash( title => $title, pfh_data => \%pfh_data, modul => $result );
    $c->render('pfhandle');

};


sub reportType_list {

    my $c = shift;
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    my $rec = $cdb->get('altqmail');
    my $altqmail = ($cdb->get('altqmail')->value || 0) if $rec;

    return [[ $c->l('pfh_LIST_QUEUE') => 'list-queues' ],
	    [ $c->l('pfh_LIST_LOCAL_QUEUE') => 'list-local-queue' ],
	    [ $c->l('pfh_LIST_REMOTE_QUEUE') => 'list-remote-queue' ],
	    [ $c->l('pfh_RESEND_QUEUE') => 'resend' ]] 
	    unless $altqmail;

    return [[ $c->l('pfh_LIST_QUEUE') => 'list-queues' ],
	    [ $c->l('pfh_LIST_LOCAL_QUEUE') => 'list-local-queue' ],
	    [ $c->l('pfh_LIST_REMOTE_QUEUE') => 'list-remote-queue' ],
	    [ $c->l('pfh_RESEND_QUEUE') => 'resend' ],
	    [ "altqmail: ". $c->l('pfh_LIST_QUEUE') => 'alt-list-queues' ],
	    [ "altqmail: ". $c->l('pfh_LIST_LOCAL_QUEUE') => 'alt-list-local-queue' ],
	    [ "altqmail: ". $c->l('pfh_LIST_REMOTE_QUEUE') => 'alt-list-remote-queue' ],
	    [ "altqmail: ". $c->l('pfh_RESEND_QUEUE') => 'alt-resend' ]];
}


#------------------------------------------------------------
# subroutine to showListQueues
#------------------------------------------------------------
sub showListQueues {

    my ($c, $altq) = @_;
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    my $out = '';
    my $reporttype = 'list-queues';

    my $opt = ($altq ? 'altqmail: ' : '');
    $out .= sprintf("<h2>%s</h2><br>", $opt . $c->l('pfh_SHOWLISTQUEUES'));
    $out .= sprintf("%s<br>%s", $c->l('pfh_VIEW_TIME'),  scalar localtime(time));

    my $MailQueues = `/usr/sbin/pfHandle -l`;
    $MailQueues =~ s/</'/g;
    $MailQueues =~ s/>/'/g;

    $MailQueues = AddLinks($MailQueues, $altq, $reporttype);

    $out .= sprintf "<pre>";
    $out .= "$MailQueues";
    $out .= sprintf "</pre>";
    $out .= sprintf "<input type=hidden name=\"Report_type\" value=\"$reporttype\">";
    return $out;
}


#------------------------------------------------------------
# subroutine to showListLocalQueue
#------------------------------------------------------------
sub showListLocalQueue {

    my ($c, $altq) = @_;
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    my $out = '';
    my $reporttype = 'list-local-queue';

    my $opt = ($altq ? 'altqmail: ' : '');
    $out .= sprintf("<h2>%s</h2><br>", $opt . $c->l('pfh_LIST_LOCAL_QUEUE'));
    $out .= sprintf("%s<br>%s", $c->l('pfh_VIEW_TIME'),  scalar localtime(time));

    my $LocalQueue = `/usr/sbin/pfHandle -a`;
    $LocalQueue =~ s/</'/g;
    $LocalQueue =~ s/>/'/g;

    $LocalQueue = AddLinks($LocalQueue, $altq, $reporttype);

    $out .= sprintf "<pre>";
    $out .= "$LocalQueue";
    $out .= sprintf "</pre>";
    $out .= sprintf "<input type=hidden name=\"Report_type\" value=\"$reporttype\">";
    return $out;
}


#------------------------------------------------------------
# subroutine to showListRemoteQueue
#------------------------------------------------------------
sub showListRemoteQueue {

    my ($c, $altq) = @_;
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    my $out = '';
    my $reporttype = 'list-remote-queue';

    my $opt = ($altq ? 'altqmail: ' : '');
    $out .= sprintf("<h2>%s</h2><br>", $opt . $c->l('pfh_LIST_REMOTE_QUEUE'));
    $out .= sprintf("%s<br>%s", $c->l('pfh_VIEW_TIME'),  scalar localtime(time));

    my $RemoteQueue = `/usr/sbin/pfHandle -d`;
    $RemoteQueue =~ s/</'/g;
    $RemoteQueue =~ s/>/'/g;

    $RemoteQueue = AddLinks($RemoteQueue, $altq, $reporttype);

    $out .= sprintf "<pre>";
    $out .= "$RemoteQueue";
    $out .= sprintf "</pre>";
    $out .= sprintf "<input type=hidden name=\"Report_type\" value=\"$reporttype\">";
    return $out;
}


#------------------------------------------------------------
# subroutine to send ALARM to qmail
#------------------------------------------------------------
sub resend {

    my ($c, $altq) = @_;
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    my $out = '';
    my $reporttype = 'resend';

    my $opt = ($altq ? 'altqmail: ' : '');
    $out .= sprintf("<h2>%s</h2><br>", $opt . $c->l('pfh_TRY_SEND_QUEUE'));
    $out .= sprintf("%s<br>%s", $c->l('pfh_SEND_QUEUE_AT'), scalar localtime(time));

    my $Res = `/usr/sbin/pfHandle -f`;
    $Res =~ s/</'/g;
    $Res =~ s/>/'/g;

    $Res = AddLinks($Res, $altq, $reporttype);

    $out .= sprintf "<pre>";
    $out .= "$Res";
    $out .= sprintf "</pre>";
    $out .= sprintf "<input type=hidden name=\"Report_type\" value=\"$reporttype\">";
    $out .= sprintf "<h3>Done</h3>";
    return $out;
}


sub AddLinks {

        my ($queues, $altq, $reporttype) = @_;

        my @splitq = split(/\n/, $queues);

        for (my $i = 0; $i < $#splitq; $i++) {
	       if ($splitq[$i] =~ /^([0-9A-F]+)$/ ) {
                        $splitq[$i] = "<a href=\"pfhandle2?trt=MSG&msgid=$1&Report_type=$reporttype\">$1</a>";
                }
        }
        $queues = join("\n", @splitq);

        return $queues;
}


#------------------------------------------------------------
# subroutine to showDeleteMessageNumber
#------------------------------------------------------------
sub showDeleteMessageNumber {

    my ($c, $msgid, $altq, $reporttype) = @_;
	$cdb = esmith::ConfigDB::UTF8->open() || die 'Cannot open configuration base';

    if ($msgid =~ /^([0-9A-F]+)$/ ) {
       $msgid = $1;
    } else {
       $msgid = undef;
    }

    my $out = '';

    my $opt = ($altq ? 'altqmail: ' : '');
    $out .= sprintf("<h2>%s</h2><br>", $opt . $c->l('pfh_DELETE_MSG_TITLEB'));
    $out .= sprintf("%s", $c->l('pfh_DELETE_MESSAGE'));

    my $Message = `/usr/sbin/pfHandle -m$msgid|head -100`;

    $out .= sprintf "<pre>";
    $out .= "<textarea name=\"message\" rows=30 cols=80>$Message</textarea>";
    $out .= sprintf "</pre>";
    $out .= sprintf "<input type=hidden name=\"Report_type\" value=\"$reporttype\">";
    return $out;
}


sub deleteMessageNumber {

    my ($c, $msgid, $altq, $reporttype) = @_;

    if ($msgid =~ /^([0-9A-F]+)$/ ) {
       $msgid = $1;
    } else {
       $msgid = undef;
    }

    my $out = '';
    my $Output = `/usr/sbin/pfHandle -D$msgid`;

    $out .= sprintf "<pre>";
    $out .= "$Output";
    $out .= sprintf "</pre>";
    $out .= sprintf "<input type=hidden name=\"Report_type\" value=\"$reporttype\">";
    return $out;

}


1;